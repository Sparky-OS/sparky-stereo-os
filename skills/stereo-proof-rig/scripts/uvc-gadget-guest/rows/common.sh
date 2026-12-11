# The real-driver camera rig (row 682): sourced by the row scripts in the guest (as root).
# Each row prints PASS, FAIL or GAP with what it read; the camera's side of every row is the feeder's log (what uvcvideo asked
# the device for: PROBE SET_CUR, COMMIT, STREAMON), read between marks.
. /kit/uvc-gadget-guest/guest/lib.sh
H=$(hostnode)
row() { local s=FAIL; [ "$2" = 0 ] && s=PASS; echo "$s $1: $3"; }
gap() { echo "GAP $1: $2"; }
waitfor() { local end=$(($(date +%s) + $1)); shift; until "$@" >/dev/null 2>&1; do [ "$(date +%s)" -ge "$end" ] && return 1; sleep 0.2; done; }
pwjson() { P pw-dump 2>/dev/null; }
# the camera's PipeWire node (WirePlumber's own V4L2 monitor made it from the real device)
cam_field() { # cam_field KEY: a property of the camera's node (node.name, id, state)
	pwjson | python3 -c "
import json,sys
for o in json.load(sys.stdin):
    i=o.get('info') or {}
    p=i.get('props') or {}
    if o.get('type','').endswith('Node') and p.get('media.class')=='Video/Source' and p.get('api.v4l2.path')=='$H':
        print({'id':o['id'],'state':i.get('state'),'node.name':p.get('node.name')}.get('$1', p.get('$1','')))
        break"
}
CAM=$(cam_field node.name)
CLI() { P sparky-stereo-camera "$@"; }
# a program started as `P PROGRAM ... &` outlives `kill $!`: $! is the subshell of the function, and runuser and the program
# live on (a gst-launch with num-buffers=600 kept a camera running 24 s after the kill and the next state's mode command was
# refused); end the person's programs of these names and wait until they are gone
endprog() { local n i; for n in "$@"; do pkill -TERM -u person -x "$n" 2>/dev/null; done; for i in $(seq 1 40); do pgrep -u person -x "$1" >/dev/null || break; sleep 0.25; done; }
# what a camera program tells PipeWire; with no caps and no media type pipewiresrc is linked to nothing ("target not found")
PWPROPS="props,media.type=Video,media.category=Capture,media.role=Camera"
held() { # the mode the device holds, from uvcvideo (VIDIOC_G_FMT, VIDIOC_G_PARM): "MJPG 2592x1944 15"
	v4l2-ctl -d "$H" --get-fmt-video --get-parm 2>/dev/null | python3 -c "
import re,sys
t=sys.stdin.read()
f=re.search(r\"Pixel Format\s*:\s*'(\w+)'\",t); s=re.search(r'Width/Height\s*:\s*(\d+)/(\d+)',t); r=re.search(r'Frames per second:\s*([\d.]+)',t)
print('%s %sx%s %g' % (f.group(1), s.group(1), s.group(2), float(r.group(1))) if f and s and r else 'unread')"
}
committed() { since "$1" | grep ' COMMIT ' | tail -n1 | sed 's/.* COMMIT //; s/ fps.*//; s/\.00$//'; }
streamed() { since "$1" | grep ' STREAMON ' | tail -n1 | sed 's/.* STREAMON //; s/ fps.*//'; }
probes() { since "$1" | grep -c 'PROBE SET_CUR'; }
# a camera state as the unit leaves it at plug-in: never set (the best mode), or a mode set on the page (and kept)
STATES='never yuyv720 mjpg720'
want_of() { case $1 in never) echo "MJPG 2592x1944 15" ;; yuyv720) echo "YUYV 1280x720 10" ;; mjpg720) echo "MJPG 1280x720 30" ;; esac; }
state() { # state NAME: the store set (or emptied), the camera unplugged and plugged in, the unit's apply waited for
	local w st i rc=0; w=$(want_of "$1")
	# the page's mode command is refused while a program still streams: wait for the node to rest first
	for i in $(seq 1 40); do st=$(cam_field state); [ "$st" != running ] && [ "$st" != idle ] && break; sleep 0.5; done
	rm -f /home/person/.config/sparky-stereo-camera/cameras.ini
	# the camera's node name, when the row began before WirePlumber listed it (a node made through the adapter is listed
	# a moment later): without it the page's mode command names no camera
	[ -n "$CAM" ] || { waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"api.v4l2.path\": \"$H\"')\" ]"; CAM=$(cam_field node.name); }
	case $1 in
	yuyv720) CLI mode "$CAM" YUYV 1280x720 10 >/tmp/state-mode.txt 2>&1; rc=$? ;;
	mjpg720) CLI mode "$CAM" MJPG 1280x720 30 >/tmp/state-mode.txt 2>&1; rc=$? ;;
	esac
	[ "$rc" = 0 ] || echo "state $1: the page's mode command failed ($rc): $(head -c 300 /tmp/state-mode.txt)"
	# the Camera page 0.1.7 and earlier answered 0 when its store could not be written (a ~/.config made by root): the store
	# is read, so a state without its saved mode is said (continuation 9)
	case $1 in yuyv720 | mjpg720) grep -q '^format=' /home/person/.config/sparky-stereo-camera/cameras.ini 2>/dev/null ||
		echo "state $1: the page's store holds no mode after its mode command ($(stat -c '%U %a' /home/person/.config 2>&1))" ;; esac
	bash "$K/guest/gadget.sh" unplug >/dev/null
	bash "$K/guest/gadget.sh" plug >/dev/null
	H=$(hostnode)
	waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"api.v4l2.path\": \"$H\"')\" ]"
	CAM=$(cam_field node.name)
	# the unit sets the mode a few seconds after the camera appears; wait until the device holds it (sleep between reads,
	# each read opens the device and the unit's close watch answers it)
	local i
	for i in $(seq 1 20); do [ "$(held)" = "$w" ] && break; sleep 1; done
	echo "state $1: camera $CAM on $H holds [$(held)], wanted [$w]"
}
suspended() { [ "$(cam_field state)" = suspended ]; }
