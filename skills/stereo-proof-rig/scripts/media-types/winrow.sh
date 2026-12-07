#!/bin/bash
# SPDX-License-Identifier: MIT
# winrow.sh OUT STEP...: one KDE session in the rig (the person, Stereo KWin --virtual 1920x1080, as session.sh starts it)
# that runs its steps in order, for rows about where KWin puts a window (row 642, continuation 10). Steps:
#   open:FILE        a double click on FILE (kioclient exec, KIO's OpenUrlJob)
#   run:COMMAND      a program started from the shell (bash -c COMMAND)
#   wait:SECONDS
#   win:LABEL        KWin's windows (kwin_windows.py) and a capture (capture.py): caps/LABEL-windows.json, caps/LABEL.png
#   eyes:LABEL:CLASS the two eyes of caps/LABEL.png inside the frame of the window of resource class CLASS (eyes.py)
#   move:CLASS:X:Y   the window of resource class CLASS moved to X,Y by a KWin script (its frame geometry, size kept)
#   mode3d           the output's side by side 3D twin mode (KWIN_VIRTUAL_STEREO_MODES), as session.sh's SHIFT sets it
# Env: PLAYERS_GPU (the Graphics page's choice for players, as decoder-row.sh writes it), TOOLS (stereo-proof-rig scripts).
set -u
OUT=${1:?out}; shift
FINAL=$OUT; [ -d /run/row ] && [ -w /run/row ] && OUT=/run/row/win
TOOLS=${TOOLS:-/tools}; HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT/caps" "$OUT/logs"
export HOME=$OUT/home XDG_RUNTIME_DIR=/tmp/rt-$$ LANG=C.UTF-8
rm -rf "$HOME"; mkdir -p "$HOME/.config" "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
export XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_SESSION_TYPE=wayland XDG_MENU_PREFIX=plasma-
export KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_VIRTUAL_STEREO_MODES=1
export QT_LOGGING_RULES="kwin_scripting.debug=true;js.debug=true"
export PIPEWIRE_RUNTIME_DIR=$XDG_RUNTIME_DIR PULSE_RUNTIME_PATH=$XDG_RUNTIME_DIR/pulse
set +u; for f in /etc/xdg/plasma-workspace/env/*.sh; do [ -r "$f" ] && . "$f"; done; set -u
mkdir -p "$HOME/.config/vlc-stereo"
printf '[core]\nfile-logging=1\nlogfile=%s/logs/vlc.log\nlog-verbose=2\n' "$OUT" > "$HOME/.config/vlc-stereo/vlcrc"
[ -n "${PLAYERS_GPU:-}" ] && printf '[Render]\nPlayers=%s\n' "$PLAYERS_GPU" >> "$HOME/.config/sparky-stereo-graphicsrc"
main() {
	pipewire > "$OUT/logs/pipewire.log" 2>&1 & pw=$!
	sleep 1.5; wireplumber > "$OUT/logs/wireplumber.log" 2>&1 & wp=$!; pipewire-pulse > "$OUT/logs/pulse.log" 2>&1 & pp=$!; sleep 1
	kwin_wayland --virtual --xwayland --socket=w --width 1920 --height 1080 > "$OUT/logs/kwin.log" 2>&1 & kp=$!
	for i in $(seq 1 160); do test -S "$XDG_RUNTIME_DIR/w" && break; sleep .25; done
	sleep 2
	export WAYLAND_DISPLAY=w DISPLAY=:0
	dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY XDG_RUNTIME_DIR XDG_CURRENT_DESKTOP > "$OUT/logs/dbus-env.log" 2>&1
	kbuildsycoca6 > "$OUT/logs/sycoca.log" 2>&1
	n=0
	for step in "$@"; do
		n=$((n + 1)); echo "$(date -u +%T.%N | cut -c1-12) $step" >> "$OUT/steps.txt"
		case $step in
			open:*) kioclient exec "${step#open:}" > "$OUT/logs/open-$n.log" 2>&1 & ;;
			run:*) bash -c "${step#run:}" > "$OUT/logs/run-$n.log" 2>&1 & ;;
			wait:*) sleep "${step#wait:}" ;;
			win:*) l=${step#win:}
				python3 "$TOOLS/kwin_windows.py" "$OUT/logs/kwin.log" > "$OUT/caps/$l-windows.json" 2>> "$OUT/logs/capture.log"
				python3 "$TOOLS/capture.py" "$OUT/caps/$l.png" > "$OUT/caps/$l.json" 2>> "$OUT/logs/capture.log" ;;
			eyes:*) IFS=: read -r _ l cls <<< "$step"
				python3 "$HERE/eyes.py" "$OUT/caps/$l.png" "$OUT/caps/$l-windows.json" "$cls" > "$OUT/caps/$l-eyes.json" 2>> "$OUT/logs/capture.log" ;;
			move:*) IFS=: read -r _ cls x y <<< "$step"
				python3 "$TOOLS/kwin_script.py" "$OUT/logs/kwin.log" "var ws = workspace.stackingOrder; for (var i = 0; i < ws.length; i++) { var w = ws[i]; if (String(w.resourceClass) == '$cls') { var g = w.frameGeometry; w.frameGeometry = {x: $x, y: $y, width: g.width, height: g.height}; } }" >> "$OUT/logs/move.log" 2>&1 ;;
			mode3d)
				m=$(kscreen-doctor -j 2>/dev/null | python3 -c "
import json, sys
o = json.load(sys.stdin)['outputs'][0]
m = [m for m in o['modes'] if m.get('stereo3D') == 1]
print('output.%s.mode.%s' % (o['name'], m[0]['id']) if m else '')")
				echo "3D mode: $m" >> "$OUT/logs/ksd.log"; [ -n "$m" ] && kscreen-doctor "$m" >> "$OUT/logs/ksd.log" 2>&1; sleep 2
				kscreen-doctor -o 2>/dev/null | sed "s/\x1b\[[0-9;]*m//g" > "$OUT/outputs.txt" ;;
			*) echo "unknown step $step" >> "$OUT/steps.txt" ;;
		esac
	done
	ps -e -o pid=,comm=,args= > "$OUT/ps.txt"
	kill $kp $pp $wp $pw 2>/dev/null; sleep 1
}
export -f main
export OUT TOOLS HERE
dbus-run-session -- bash -c 'main "$@"' main "$@"
rm -rf "$XDG_RUNTIME_DIR"
if [ "$OUT" != "$FINAL" ]; then rm -rf "$OUT/home/.cache"; mkdir -p "$FINAL"; cp -a "$OUT/." "$FINAL/"; fi
