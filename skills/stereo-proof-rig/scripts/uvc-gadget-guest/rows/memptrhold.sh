#!/bin/bash
# Row 682, continuation 12: the cause of the crash at Kamoso's effect step, without Kamoso and without luck. A GStreamer
# program as the person (pipewiresrc as a camera program names it, raw video, videoflip, fakesink) holds its first frame in
# the streaming thread (a probe on videoflip's sink pad), sets the pipeline to PAUSED meanwhile (pipewiresrc deactivates its
# stream; a camera node with no other client goes idle), waits HOLD seconds (default 2), then reads the held frame whole
# itself (gst_buffer_map through ctypes, a byte of every page) and lets it go on. It prints the frame's data address and
# whether a mapping of the process covers it at the hold and at the release (/proc/self/maps).
# Memory PipeWire lends (MemPtr, a pointer into the client node's mapping of the link's buffers) that was unmapped meanwhile
# faults at the read; memory with its own descriptor (DmaBuf, MemFd) is mapped again by GStreamer; a frame pipewiresrc copied
# is ordinary memory. Measured on stage-c11: the camera node's suspend on idle unmaps it (NOT MAPPED at the release); with
# the suspend switched off by a rule (rows/nosuspend.sh) the buffers are still taken away but the mapping stays.
# Trap: videoflip as the reader read nothing on any set (method=none, and video-direction=auto once its method resolves to
# identity at pipewiresrc's orientation tag, are passthrough: gstvideoflip.c, gst_video_flip_set_method), and a horizontal
# flip did not fault on a held frame whose memory was gone in the PAUSED pipeline (not explained): the row reads it itself.
# MEMPTR_CYCLES programs (default 10), one cycle each, in the camera state MEMPTR_STATE (default never); the run folder's
# memptr-state, memptr-cycles and memptr-pw-debug (a PIPEWIRE_DEBUG value for the program) override them. Each cycle's
# GStreamer log keeps pipewirepool's "wrap data" lines, which name the buffers' data type, and pipewiresrc's removals.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
rf() { [ -s "/results/$1" ] && tr -d '\n' <"/results/$1"; }
s=$(rf memptr-state); s=${s:-${MEMPTR_STATE:-never}}
n=$(rf memptr-cycles); n=${n:-${MEMPTR_CYCLES:-10}}
HOLD=${HOLD:-2}
# the run folder's memptr-pw-debug: a PIPEWIRE_DEBUG value for the program (its standard error is kept with each cycle),
# for example mod.client-node:5,pw.mem:5 (every buffer mapped, cleared and unmapped in the program itself)
PWD_=$(rf memptr-pw-debug)
state "$s"
serial=$(P pw-dump 2>/dev/null | python3 -c "
import json,sys
for o in json.load(sys.stdin):
    p=(o.get('info') or {}).get('props') or {}
    if o.get('type','').endswith('Node') and p.get('media.class')=='Video/Source' and p.get('api.v4l2.path')=='$H':
        print(p.get('object.serial','')); break")
echo "camera $CAM on $H, object.serial ${serial:-none}; $n cycles, the frame held $HOLD s"
cat >/tmp/memptrhold.py <<'PY'
import ctypes, re, sys, threading, time
import gi
gi.require_version('Gst', '1.0')
from gi.repository import Gst
Gst.init(None)
serial, hold = sys.argv[1], float(sys.argv[2])
p = Gst.parse_launch('pipewiresrc name=src target-object=%s stream-properties="props,media.type=Video,media.category=Capture,'
                     'media.role=Camera" ! video/x-raw ! videoflip name=flip video-direction=horiz ! fakesink sync=false' % serial)
# the held frame's data address (gst_buffer_map through ctypes; PyGObject names the C pointer only in its repr), and whether
# a mapping of this process still covers it (/proc/self/maps): PipeWire's unmapping, seen from the program itself
libgst = ctypes.CDLL('libgstreamer-1.0.so.0')
class MapInfo(ctypes.Structure):
    _fields_ = [('memory', ctypes.c_void_p), ('flags', ctypes.c_int), ('data', ctypes.c_void_p), ('size', ctypes.c_size_t),
                ('maxsize', ctypes.c_size_t), ('user_data', ctypes.c_void_p * 4), ('_gst_reserved', ctypes.c_void_p * 4)]
libgst.gst_buffer_map.argtypes = [ctypes.c_void_p, ctypes.POINTER(MapInfo), ctypes.c_int]
libgst.gst_buffer_unmap.argtypes = [ctypes.c_void_p, ctypes.POINTER(MapInfo)]
def data_address(buf):
    m = re.search(r'GstBuffer at (0x[0-9a-f]+)', repr(buf))
    if not m:
        return None
    ptr, info = int(m.group(1), 16), MapInfo()
    if not libgst.gst_buffer_map(ptr, ctypes.byref(info), 1):
        return None
    a = info.data
    libgst.gst_buffer_unmap(ptr, ctypes.byref(info))
    return a
def read_all(buf):
    # map the held frame again and read every byte of it, as an element reading the frame does: memory PipeWire lent and
    # has unmapped faults here; memory with its own descriptor is mapped again; a copy is ordinary memory
    m = re.search(r'GstBuffer at (0x[0-9a-f]+)', repr(buf))
    ptr, info = int(m.group(1), 16), MapInfo()
    if not libgst.gst_buffer_map(ptr, ctypes.byref(info), 1):
        return None
    # read in place, one byte a page: a copy of the whole frame (ctypes.string_at) allocates 20 MB, and the kernel gave
    # that allocation the very range PipeWire had just unmapped, so the copy read its own new zero pages and did not fault
    p8 = ctypes.cast(info.data, ctypes.POINTER(ctypes.c_ubyte))
    s = sum(p8[i] for i in range(0, info.size, 4096))
    libgst.gst_buffer_unmap(ptr, ctypes.byref(info))
    return s
def mapped(a):
    for line in open('/proc/self/maps'):
        lo, hi = (int(x, 16) for x in line.split()[0].split('-'))
        if lo <= a < hi:
            return 'mapped (%s)' % line.split()[0]
    return 'NOT MAPPED'
got = threading.Event()
release = threading.Event()
held = []
def probe(pad, info):
    # the first frame only: hold it in the streaming thread, before videoflip reads it
    if not held:
        b = info.get_buffer()
        held.append(b)
        addr = data_address(b)
        print('MEMPTR holding a frame of %d bytes at %.6f, data at %s: %s' % (b.get_size(), time.time(), hex(addr) if addr else '?', mapped(addr) if addr else '?'), flush=True)
        got.set()
        release.wait()
        print('MEMPTR at the release the data at %s is %s' % (hex(addr) if addr else '?', mapped(addr) if addr else '?'), flush=True)
        print('MEMPTR reading the held frame at %.6f' % time.time(), flush=True)
        print('MEMPTR read the held frame whole (a byte of every page summed: %s)' % read_all(b), flush=True)
        print('MEMPTR released at %.6f; videoflip reads the frame now' % time.time(), flush=True)
    return Gst.PadProbeReturn.OK
p.get_by_name('flip').get_static_pad('sink').add_probe(Gst.PadProbeType.BUFFER, probe)
p.set_state(Gst.State.PLAYING)
if not got.wait(60):
    print('MEMPTR no frame in 60 s', flush=True)
    sys.exit(3)
# pipewiresrc deactivates its stream at PLAYING to PAUSED; a camera with no other client then stops its link
print('MEMPTR PAUSED at %.6f' % time.time(), flush=True)
p.set_state(Gst.State.PAUSED)
time.sleep(hold)
release.set()
time.sleep(1)
p.set_state(Gst.State.NULL)
print('MEMPTR cycle ended without a fault', flush=True)
PY
chmod 644 /tmp/memptrhold.py
faults=0
for i in $(seq 1 "$n"); do
	dm0=$(dmesg | wc -l)
	# the first cycle: every node's state change, timed (pw-mon), beside pipewiresrc's log of the same seconds
	mon=""
	if [ "$i" = 1 ]; then
		P sh -c 'pw-mon 2>/dev/null | python3 -u -c "import sys,time
for l in sys.stdin: print(\"%.6f %s\" % (time.time(), l.rstrip()))" >/tmp/memptr-pwmon.txt' &
		mon=$!
		sleep 1
	fi
	P env GST_DEBUG=pipewirepool:5,pipewiresrc:5 GST_DEBUG_NO_COLOR=1 GST_DEBUG_FILE="/tmp/memptr-gst-$i.log" ${PWD_:+PIPEWIRE_DEBUG=$PWD_} \
		timeout 120 python3 /tmp/memptrhold.py "$serial" "$HOLD" >"/tmp/memptr-$i.txt" 2>&1
	rc=$?
	if [ -n "$mon" ]; then
		sleep 1; endprog pw-mon; kill "$mon" 2>/dev/null
		gzip -c /tmp/memptr-pwmon.txt >"/results/memptr-$s-pwmon-1.txt.gz" 2>/dev/null
	fi
	line=$(dmesg | tail -n +"$((dm0 + 1))" | grep -E 'segfault|general protection|traps:' | tail -n1)
	types=$(grep -o 'wrap data ([A-Za-z]* [0-9]*)' "/tmp/memptr-gst-$i.log" 2>/dev/null | sort | uniq -c | tr -s ' ' | tr '\n' ';')
	removed=$(grep -c 'remove buffer .*queued: 0' "/tmp/memptr-gst-$i.log" 2>/dev/null)
	# a cycle fails when the program faulted, or when the held frame's memory was gone at the release (memory that comes back
	# as another allocation is read without a fault, as wrong pixels)
	{ [ "$rc" = 139 ] || [ -n "$line" ] || grep -q "^MEMPTR at the release .* is NOT MAPPED" "/tmp/memptr-$i.txt"; } && faults=$((faults + 1))
	echo "cycle $i: exit $rc; $(grep -h '^MEMPTR holding\|^MEMPTR at the release\|^MEMPTR read the held' "/tmp/memptr-$i.txt" | cut -c8- | tr '\n' ' '); data:${types:- none}; removed while held downstream: ${removed:-0}; kernel: ${line:-none}"
	gzip -c "/tmp/memptr-gst-$i.log" >"/results/memptr-$s-gst-$i.log.gz" 2>/dev/null
	cp "/tmp/memptr-$i.txt" "/results/memptr-$s-$i.txt" 2>/dev/null
	sleep 2
done
row "memptrhold-$s" "$([ "$faults" = 0 ] && echo 0 || echo 1)" "$faults of $n cycles lost the held frame's memory (a fault reading it, or not mapped at the release) while the camera's link stopped (state $s)"
