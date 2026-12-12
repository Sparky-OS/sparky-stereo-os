#!/bin/bash
# Row 682, continuation 12: Kamoso's effect step, repeated. Kamoso's camera thread crashed when an effect was chosen (1 of 30
# kamosocap runs at four processors on stage-c10 with stage-c11, 2 of 3 at one processor). Each effect choice sets Kamoso's
# whole camera pipeline to NULL and back to PLAYING (WebcamControl::updateSourceFilter), so one Kamoso start can be given
# many choices: the effects drawer is opened once and two effects are chosen in turn (Grayscale and Hue -0.5, both
# videobalance in libgstvideofilter.so), KAMOSO_EFFECTS times in all (default 40), KAMOSO_EFFECT_WAIT seconds apart (default
# 5). A Kamoso that dies is counted with the kernel's line for it (the thread's name, the library, the address) and started
# again, until every choice was made. Read from the run folder when present: kamoso-effect-state (the camera state, default
# never: MJPG 2592x1944 at 15), kamoso-effects, kamoso-gst-debug (a GST_DEBUG value for Kamoso), kamoso-pw-debug (a
# PIPEWIRE_DEBUG value for Kamoso, the client side: mod.client-node:4 logs every buffer's mapping as it is added and
# freed), and kamoso-gdb (present: Kamoso runs under gdb with breakpoints at pipewiresrc's on_remove_buffer and PipeWire's
# pw_memmap_free, each hit printed with its time and continued, and at a fatal signal the faulting address, the
# faulting thread's stack and every thread's stack; the debug symbols of the installed versions are installed first from
# the dbg share).
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
export DISPLAY=:77
X() { P env DISPLAY=:77 xdotool "$@" 2>/dev/null; }
shot() { P ffmpeg -nostdin -loglevel error -f x11grab -video_size 1280x800 -i :77 -frames:v 1 -y "$1" 2>/dev/null; }
rf() { [ -s "/results/$1" ] && tr -d '\n' <"/results/$1"; }
s=$(rf kamoso-effect-state); s=${s:-${KAMOSO_STATES:-never}}
N=$(rf kamoso-effects); N=${N:-${KAMOSO_EFFECTS:-40}}
WAIT=${KAMOSO_EFFECT_WAIT:-5}
GSTD=$(rf kamoso-gst-debug)
PWD_=$(rf kamoso-pw-debug)
GDB=""; [ -e /results/kamoso-gdb ] && GDB=1
# the two effects chosen in turn: positions in the 1280x800 window with the drawer open (the run folder's
# kamoso-effect-at and kamoso-effect2-at, "X Y"); Grayscale and Hue -0.5 by default, Bulge (177 260) and Kaleidoscope
# (177 525) are geometric transforms that read their input frame for the whole of each frame's processing
EA=$(rf kamoso-effect-at); EA=${EA:-${KAMOSO_EFFECT_AT:-177 610}}
EB=$(rf kamoso-effect2-at); EB=${EB:-${KAMOSO_EFFECT2_AT:-60 525}}
echo "processors in the guest: $(nproc); state $s; $N effect choices at ($EA) and ($EB) in turn, $WAIT s apart; gdb ${GDB:-no}; GST_DEBUG ${GSTD:-none}; PIPEWIRE_DEBUG ${PWD_:-none}"
if [ -n "$GDB" ]; then
	# the debug symbols of exactly the installed versions (a symbol file of another build is ignored by gdb)
	for p in kamoso gstreamer1.0-pipewire libpipewire-0.3-0t64 libpipewire-0.3-modules gstreamer1.0-plugins-good gstreamer1.0-qt6; do
		v=$(dpkg-query -W -f='${Version}' "$p" 2>/dev/null) || continue
		f=$(ls /sets/dbg/"$p"-dbgsym_"${v#*:}"_amd64.deb 2>/dev/null | head -n1)
		if [ -n "$f" ]; then dpkg -i "$f" >/dev/null 2>&1 && echo "debug symbols: $p-dbgsym $v" || echo "debug symbols: $p-dbgsym $v did not install"
		else echo "debug symbols: none for $p $v in the dbg share"; fi
	done
	cat >/tmp/kamoso-effect.gdb <<'GDB'
set pagination off
set confirm off
set width 0
set print thread-events off
set print inferior-events off
set breakpoint pending on
handle SIGPIPE nostop noprint pass
handle SIGTERM nostop noprint pass
handle SIGINT nostop noprint pass
handle SIGUSR1 nostop noprint pass
handle SIGUSR2 nostop noprint pass
# Each breakpoint is a gdb.Breakpoint whose stop() prints its line (and a short stack) and returns False: the program never
# stops there, so `run` returns only at a fatal signal and the lines after it describe that signal. (Continuation 12's first
# catches used `commands ... continue` blocks: an error inside one ended gdb's batch script and Kamoso with it, since
# pw_memmap_free(NULL) is a valid call, and the script's own lines after `run` ran at a breakpoint's stop as well.)
python
import gdb, time
class Note(gdb.Breakpoint):
    def __init__(self, spec, cond, exprs, frames):
        super().__init__(spec)
        self.cond_expr, self.exprs, self.frames = cond, exprs, frames
    def stop(self):
        try:
            if self.cond_expr and not int(gdb.parse_and_eval(self.cond_expr)):
                return False
            vals = '; '.join('%s = %s' % (e, gdb.parse_and_eval(e)) for e in self.exprs)
            print('GDB %.6f %s, thread %d: %s' % (time.time(), self.location, gdb.selected_thread().num, vals), flush=True)
            if self.frames:
                print(gdb.execute('bt %d' % self.frames, to_string=True), end='', flush=True)
        except gdb.error as e:
            print('GDB %.6f %s: %s' % (time.time(), self.location, e), flush=True)
        return False
Note('on_remove_buffer', 'b != 0 && b->user_data != 0',
     ['((GstPipeWirePoolData *) b->user_data)->buf', '((GstPipeWirePoolData *) b->user_data)->queued',
      'b->buffer->datas[0].type', 'b->buffer->datas[0].data', 'b->buffer->datas[0].maxsize'], 0)
Note('pw_memmap_free', 'map != 0', ['map->ptr', 'map->size'], 5)
end
run
python print("GDB %.6f stopped" % __import__("time").time())
info program
printf "GDB fault address %p\n", $_siginfo._sifields._sigfault.si_addr
printf "GDB faulting thread %d\n", $_thread
bt 40
bt full 6
info threads
thread apply all bt 25
GDB
	chmod 644 /tmp/kamoso-effect.gdb
fi
PICS=/home/person/Pictures
VIDS=/home/person/Videos
P mkdir -p "$PICS" "$VIDS"
# camerabin has a sound source beside the camera: the silent virtual microphone of kamosocap
P pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=rig-mic node.description="Rig microphone" media.class=Audio/Source/Virtual object.linger=true audio.position=[ FL FR ] }' >/dev/null 2>&1
sleep 1
state "$s"
P sh -c 'Xvfb :77 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 & echo $! >/tmp/xvfb.pid'
sleep 1
LOG=/tmp/kamoso-effect.txt
: >"$LOG"
starts=0 choices=0 crashes=0 pid=""
crashlines=()
start_kamoso() {
	starts=$((starts + 1))
	mark "keff-$starts"
	echo "== kamoso start $starts $(date -u +%T.%3N), after $choices choice(s)" >>"$LOG"
	local gst=""
	[ -n "$GSTD" ] && gst="GST_DEBUG=$GSTD GST_DEBUG_NO_COLOR=1 GST_DEBUG_FILE=/tmp/kamoso-effect-gst-$starts.log"
	if [ -n "$GDB" ]; then
		P env -u QT_QUICK_BACKEND DISPLAY=:77 QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 "QT_MESSAGE_PATTERN=%{time hh:mm:ss.zzz} %{message}" \
			${gst:+$gst} ${PWD_:+PIPEWIRE_DEBUG=$PWD_} \
			timeout 1800 gdb -q -batch -x /tmp/kamoso-effect.gdb --args kamoso >"/tmp/kamoso-effect-gdb-$starts.txt" 2>&1 &
	else
		P env -u QT_QUICK_BACKEND DISPLAY=:77 QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 "QT_MESSAGE_PATTERN=%{time hh:mm:ss.zzz} %{message}" \
			${gst:+$gst} ${PWD_:+PIPEWIRE_DEBUG=$PWD_} \
			timeout 1800 kamoso >>"$LOG" 2>&1 &
	fi
	pid=$!
	local i win=""
	for i in 1 2 3; do
		win=$(timeout 90 env DISPLAY=:77 runuser -u person -- xdotool search --sync --onlyvisible --name Kamoso 2>/dev/null | tail -n1)
		[ -n "$win" ] || continue
		X windowmove "$win" 0 0 windowsize "$win" 1280 800
		sleep 1
		[ "$(X getwindowgeometry "$win" | sed -n 's/.*Geometry: //p')" = 1280x800 ] && break
	done
	echo "kamoso start $starts: window ${win:-none}"
	sleep "${KAMOSO_WAIT:-15}"
	# the effects drawer: its handle, the drawer's white page looked for under it, up to three clicks
	local tries=0 white=0
	while [ "$tries" -lt 3 ]; do
		tries=$((tries + 1))
		X mousemove 20 22 click 1
		sleep 3
		shot /tmp/kamoso-effect-drawer.png
		white=$(ffmpeg -nostdin -loglevel error -i /tmp/kamoso-effect-drawer.png -vf crop=340:140:5:60 -f rawvideo -pix_fmt gray - 2>/dev/null |
			python3 -c "import sys; b=sys.stdin.buffer.read(); print(int(100*sum(1 for x in b if x > 230)/max(len(b),1)))")
		[ "${white:-0}" -ge 50 ] && break
	done
	echo "kamoso start $starts: effects drawer ${white:-0} % white after $tries click(s)"
}
alive() { pgrep -u person -x kamoso >/dev/null; }
dm0=$(dmesg | wc -l)
start_kamoso
while [ "$choices" -lt "$N" ]; do
	if ! alive; then
		# Kamoso died: its kernel line (a process under gdb gets none: gdb's output says it)
		crashes=$((crashes + 1))
		line=$(dmesg | tail -n +"$((dm0 + 1))" | grep -E 'segfault|general protection|traps:' | tail -n1)
		dm0=$(dmesg | wc -l)
		[ -n "$GDB" ] && line="gdb: $(grep -m1 -E 'received signal' "/tmp/kamoso-effect-gdb-$starts.txt")"
		crashlines+=("after choice $choices: ${line:-no kernel line}")
		echo "kamosoeffect: Kamoso start $starts ended after choice $choices: ${line:-no kernel line}"
		[ -n "$GDB" ] && break
		start_kamoso
		continue
	fi
	choices=$((choices + 1))
	if [ $((choices % 2)) = 1 ]; then at=$EA; else at=$EB; fi
	echo "== choice $choices at $at $(date -u +%T.%3N)" >>"$LOG"
	# shellcheck disable=SC2086
	X mousemove $at click 1
	sleep "$WAIT"
done
# the last choice gets its wait too; then a Kamoso still alive is ended by name
alive || { [ "$choices" -ge "$N" ] && { crashes=$((crashes + 1)); crashlines+=("after choice $choices: $(dmesg | tail -n +"$((dm0 + 1))" | grep -E 'segfault|general protection|traps:' | tail -n1)"); }; }
shot "/results/kamoso-effect-$s-last.png"
kill "$pid" 2>/dev/null; endprog kamoso; endprog gdb; wait "$pid" 2>/dev/null
kill "$(cat /tmp/xvfb.pid)" 2>/dev/null
cp "$LOG" "/results/kamoso-effect-$s-log.txt" 2>/dev/null
for f in /tmp/kamoso-effect-gdb-*.txt; do [ -e "$f" ] && cp "$f" /results/; done
for f in /tmp/kamoso-effect-gst-*.log; do [ -e "$f" ] && gzip -c "$f" >"/results/$(basename "$f").gz"; done
echo "kamosoeffect $s: $choices effect choices, Kamoso started $starts time(s), $crashes crash(es)"
for l in "${crashlines[@]}"; do echo "  crash $l"; done
echo "kernel lines of the row: $(dmesg | grep -cE 'segfault|general protection|traps:') since boot"
