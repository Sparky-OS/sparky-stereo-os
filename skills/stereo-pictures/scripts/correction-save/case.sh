#!/bin/sh
# Inside the rig, under dbus-run-session: case.sh OUT NAME STEPFILE FIXTURE PROGRAM...
# One fresh Stereo KWin (virtual output, its 3D twin modes listed: TD=1, the default) per case; the fixture is copied
# from /fx into /work and the program opens it there. Environment (row 747; nothing of it set, a case runs as before):
#   SEED="LAYOUT ORDER [VIEWS]"  a person's choice kept for the fixture before the program starts (/halfsize/seed.py)
#   WLREC=1                      the program runs with the proof rig's wlrec.so (/rigbin): every buffer it commits on a
#                                surface declared full side by side, with its viewport destination (OUT/NAME.wlrec)
#   REFUSE=1                     the stereo declaration is refused (the proof rig's refuse-shim.so in /rigbin)
# Steps (one per line):
#   cap TAG       both eyes through ScreenShot2 (2560 wide while a pair is shown on the 1280x800 output, 1280 when flat)
#   shape TAG E   a capture and /halfsize/shape.py's measure of it, E the predicted shape of the shown picture (16/9)
#   state TAG     the fixture's SHA-256, times, attributes, marks (independent parser) and the shared store's entries
#   in STEPS      fake input steps (see the proof rig's fakeinput.c); max: the window to the whole output
#   wait S        sleep; win TAG: KWin's window list; js CODE: a KWin script; kd ARGS: kscreen-doctor (an output's 3D mode;
#                 TD=1 only lists the twins and the output starts 2D, so a program that draws per eye only on a stereo
#                 screen, Dolphin's view, needs `kd output.Virtual-0.mode.2` first; Gwenview declares its pair on any output)
#   seed ARGS     /halfsize/seed.py on the current file while the program runs
#   (at the end) the program's exit status is printed and decides the case with the steps: 0 or 143, anything else is rc 6
#   restart       the program ended and started again on the current file (a new process, the same home)
#   rename NAME   the next restart, state and the end take NAME (the program's own steps renamed the fixture before)
# First written for the guides of ORDER 38, extended for ORDER 746 (the file state and the fixture copy) and row 747 (the
# choice kept before the start, the buffers handed over, a refused declaration, the shape, restarts and renames).
set -u
out=$1; name=$2; steps=$3; fixture=$4; shift 4
export XDG_RUNTIME_DIR=/tmp/xdg-$(id -u); mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
export KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1
[ "${TD:-1}" = 1 ] && export KWIN_VIRTUAL_STEREO_MODES=1
export XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
work=$HOME/work; mkdir -p "$work" "$XDG_STATE_HOME" "$XDG_CACHE_HOME"
cp "/fx/$fixture" "$work/$fixture"
file=$work/$fixture
[ -z "${SEED:-}" ] || python3 /halfsize/seed.py "$file" $SEED > "$out/$name.seed.txt" 2>&1
# The services the bus starts by itself (kded6, kactivitymanagerd, ksecretd, the portal, a file manager asked over D-Bus)
# get the bus's environment, not this script's: without the session's display every one of them aborts (row 1316).
dbus-update-activation-environment WAYLAND_DISPLAY=sub QT_QPA_PLATFORM=wayland "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR" "XDG_STATE_HOME=$XDG_STATE_HOME" "XDG_CACHE_HOME=$XDG_CACHE_HOME"
kwin_wayland --virtual --socket=sub --width ${W:-1280} --height ${H:-800} >"$out/$name.kwin.log" 2>&1 &
kp=$!
i=0; while [ ! -S "$XDG_RUNTIME_DIR/sub" ] && [ $i -lt 60 ]; do sleep 0.5; i=$((i+1)); done
[ -S "$XDG_RUNTIME_DIR/sub" ] || { echo "kwin did not start"; exit 3; }
export WAYLAND_DISPLAY=sub QT_QPA_PLATFORM=wayland
sleep 2
mkfifo "$XDG_RUNTIME_DIR/in" "$XDG_RUNTIME_DIR/ack"
/opt/rig/bin/fakeinput --serve "$XDG_RUNTIME_DIR/in" "$XDG_RUNTIME_DIR/ack" >"$out/$name.fakeinput.log" 2>&1 &
fp=$!
exec 7>"$XDG_RUNTIME_DIR/in" 8<"$XDG_RUNTIME_DIR/ack"
python3 /rig/filestate.py "$file" "$XDG_STATE_HOME" > "$out/$name.state-0-opened.json"
run=0
start() {
	run=$((run+1))
	preload=
	if [ "${WLREC:-0}" = 1 ]; then
		mkdir -p "$out/$name.wlrec"
		preload=/rigbin/wlrec.so
		export WLREC_DIR=$out/$name.wlrec WLREC_MAX=${WLREC_MAX:-6}
	fi
	if [ "${REFUSE:-0}" = 1 ]; then
		preload="${preload:+$preload:}/rigbin/refuse-shim.so"
		export STEREO_REFUSE=1
	fi
	# the first run's logs keep the names the earlier rows used
	suffix=; [ $run = 1 ] || suffix=$run
	LD_PRELOAD=$preload LIBGL_ALWAYS_SOFTWARE=${SW:-1} WAYLAND_DEBUG=client "$@" "$file" >"$out/$name.prog$suffix.log" 2>"$out/$name.wl$suffix.log" &
	pp=$!
	sleep ${WAIT:-10}
}
start "$@"
rc=0
while IFS= read -r line; do
  cmd=${line%% *}; arg=${line#* }
  case $cmd in
    '#'*|'') ;;
    wait) sleep $arg ;;
    cap) python3 /scripts/capture.py "$out/$name.$arg.png" >"$out/$name.$arg.json" 2>>"$out/$name.capture.err" || { echo "capture $arg failed"; rc=1; } ;;
    shape) tag=${arg%% *}; expect=${arg#* }
      python3 /scripts/capture.py "$out/$name.$tag.png" >"$out/$name.$tag.json" 2>>"$out/$name.capture.err" || { echo "capture $tag failed"; rc=1; }
      python3 /halfsize/shape.py --expect "$expect" "$out/$name.$tag.png" >> "$out/$name.shape.jsonl" ;;
    state) python3 /rig/filestate.py "$file" "$XDG_STATE_HOME" > "$out/$name.state-$arg.json" || { echo "state $arg: broken file"; rc=5; } ;;
    in) echo "$arg" >&7; read -r r <&8; [ "$r" = ok ] || { echo "input refused: $arg ($r)"; rc=2; } ;;
    max) python3 /scripts/kwin_script.py "$out/$name.kwin.log" 'var l=workspace.windowList();for(var i=0;i<l.length;i++){if(l[i].normalWindow){l[i].frameGeometry={x:0,y:0,width:'"${W:-1280}"',height:'"${H:-800}"'};}}' ;;
    win) python3 /scripts/kwin_windows.py "$out/$name.kwin.log" > "$out/$name.$arg.win.json" 2>>"$out/$name.capture.err" ;;
    js) python3 /scripts/kwin_script.py "$out/$name.kwin.log" "$arg" ;;
    kd) kscreen-doctor $arg >>"$out/$name.kd.log" 2>&1 ;;
    seed) python3 /halfsize/seed.py "$file" $arg >> "$out/$name.seed.txt" 2>&1 ;;
    rename) file=$work/$arg ;;
    restart) kill $pp 2>/dev/null; wait $pp 2>/dev/null; sleep 1; start "$@" ;;
    *) echo "bad step: $line"; rc=4 ;;
  esac
done < "$steps"
for log in "$out/$name".wl*.log; do
  grep -E 'kde_stereo_content|set_content|get_subsurface|place_below|wp_viewport#[0-9]+\.set_destination' "$log" | grep -v -E 'wl_registry'
done > "$out/$name.decl.txt"
# The program's own end is part of the verdict: still running, it is ended here and has 20 s for it; a program that ended
# before with another status than 0, or that answers SIGTERM with anything but 0 or 143, fails the case (rc 6).
if kill -0 $pp 2>/dev/null; then
  how="ended by the case"
  kill $pp 2>/dev/null
  ( i=0; while kill -0 $pp 2>/dev/null && [ $i -lt 20 ]; do sleep 1; i=$((i+1)); done; kill -9 $pp 2>/dev/null ) &
else
  how="ended by itself"
fi
wait $pp 2>/dev/null; ps=$?
echo "$name program $how, status $ps"
case $ps in 0|143) ;; *) rc=6 ;; esac
sleep 1; kill $kp 2>/dev/null; exec 7>&- 8<&-; kill $fp 2>/dev/null; wait 2>/dev/null
[ ! -f "$file" ] || cp "$file" "$out/$name.final.${fixture##*.}"
echo "$name rc=$rc"; exit $rc
