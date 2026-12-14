#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# A DESKTOP_PROBE for login-splash/login.sh (row 822): once the Plasma desktop is up, open one case's elements, place them with a KWin
# script, list KWin's windows and capture both eyes twice, a second apart.
# Env (through login-splash/run-case.sh): CASE, PROBE (the case), W, H, SCALE; /rig-bin holds caption-client and fakeinput
# (build them with wayland-scanner from wlr-layer-shell-unstable-v1.xml beside this file and ../build-fakeinput.sh).
# Cases: stack (an active window over two inactive ones), caption-partial and caption-full (the same with a caption overlay as
# Kaption makes it, a box or the whole width), caption-other (the same box with the namespace krdp-headset, a notice of
# another program), menu (a menu and its sub-menu), tooltip, notification, osd (the volume on-screen display), lock.
set -u
export WAYLAND_DISPLAY=wayland-0 QT_QPA_PLATFORM=wayland
R=/rig-scripts
log=$CASE/session.log
read -r lw lh <<< "$(python3 -c "s=float('${SCALE:-1}'); print(round($W/s), round($H/s))")"
geom() { python3 -c "print(round($lw*$1), round($lh*$2), round($lw*$3), round($lh*$4))"; }
pids=()
start() { "$@" >> "$CASE/clients.log" 2>&1 & pids+=($!); }
place_js() {
	# name x y w h (fractions of the logical output) ...; then the active one
	local js="var ws = workspace.stackingOrder; var g = {};" x y w h
	while [ $# -ge 5 ]; do
		read -r x y w h <<< "$(geom "$2" "$3" "$4" "$5")"
		js+="g['$1'] = {x: $x, y: $y, width: $w, height: $h};"
		shift 5
	done
	js+="for (var i = 0; i < ws.length; i++) { var c = ws[i]; if (g[c.caption]) { c.frameGeometry = g[c.caption]; } }"
	js+="for (var i = 0; i < ws.length; i++) { if (ws[i].caption == '${ACTIVE:-rig-active}') { workspace.activeWindow = ws[i]; } }"
	python3 $R/kwin_script.py "$log" "$js" >> "$CASE/clients.log" 2>&1
}
stack() {
	start python3 $R/caption-overlay/rig_clients.py window rig-inactive-1 0 0 255 400 300
	sleep 1.5
	start python3 $R/caption-overlay/rig_clients.py window rig-inactive-2 255 140 0 400 300
	sleep 1.5
	start python3 $R/caption-overlay/rig_clients.py window rig-active 0 200 0 400 300
	sleep 2
	place_js rig-inactive-1 0.05 0.09 0.36 0.46 rig-inactive-2 0.60 0.11 0.34 0.42 rig-active 0.29 0.30 0.42 0.61
	sleep 1.5
}
echo "probe $PROBE start $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$CASE/marks.txt"
case $PROBE in
stack)
	stack ;;
caption-partial)
	stack; start /rig-bin/caption-client --width 600 --height 60 --margin 40; sleep 2 ;;
caption-full)
	stack; start /rig-bin/caption-client --full --height 60 --margin 40; sleep 2 ;;
caption-other)
	stack; start /rig-bin/caption-client --scope krdp-headset --width 600 --height 60 --margin 40; sleep 2 ;;
menu)
	start python3 $R/caption-overlay/rig_clients.py menu rig-active 0 200 0 400 300
	sleep 1.5
	place_js rig-active 0.20 0.20 0.60 0.60
	sleep 1
	# the click Qt needs before it makes a menu, in the middle of the window, through KWin's fake input
	/rig-bin/fakeinput "m:$((lw / 2)),$((lh / 2))" s:300 b:272 >> "$CASE/clients.log" 2>&1
	sleep 3 ;;
tooltip)
	start python3 $R/caption-overlay/rig_clients.py tooltip rig-active 0 200 0 400 300
	sleep 1.5
	place_js rig-active 0.20 0.20 0.60 0.60
	sleep 3 ;;
notification)
	notify-send -t 600000 -a "Row 822 rig" "A notification of the rig" "A control of the caption row: its level must not change." >> "$CASE/clients.log" 2>&1
	sleep 3 ;;
osd)
	gdbus call --session --dest org.kde.plasmashell --object-path /org/kde/osdService --method org.kde.osdService.volumeChanged 50 100 >> "$CASE/clients.log" 2>&1
	sleep 0.8 ;;
player)
	# a full side by side film, the left view red and the right blue, marked in Matroska, with its own subtitle track
	ffmpeg -hide_banner -loglevel error -f lavfi -i 'color=c=red:s=960x540:r=25:d=10' -f lavfi -i 'color=c=blue:s=960x540:r=25:d=10' \
		-i $R/caption-overlay/sub.srt -filter_complex '[0:v][1:v]hstack[v]' -map '[v]' -map 2:s -c:v libx264 -crf 18 -pix_fmt yuv420p \
		-metadata:s:v:0 stereo_mode=left_right -c:s srt "$XDG_RUNTIME_DIR/film.mkv" >> "$CASE/clients.log" 2>&1
	# on a row whose programs draw on the software renderer (KWin alone on the NVIDIA card) mpv refuses it and its fallback
	# to X11 aborts (vo_x11_init: Assertion !vo->x11 failed): --gpu-sw lets it draw there
	start mpv --no-config --no-audio --gpu-sw=yes --title=rig-player --start=3 --pause --sid=1 --osd-level=0 "$XDG_RUNTIME_DIR/film.mkv"
	sleep 4
	ACTIVE=rig-player place_js rig-player 0.15 0.15 0.70 0.60
	sleep 2 ;;
lock)
	gdbus call --session --dest org.freedesktop.ScreenSaver --object-path /ScreenSaver --method org.freedesktop.ScreenSaver.Lock >> "$CASE/clients.log" 2>&1
	sleep 5 ;;
*)
	echo "unknown PROBE $PROBE" >> "$CASE/clients.log"; exit 2 ;;
esac
python3 $R/kwin_windows.py "$log" > "$CASE/windows.json" 2> "$CASE/windows.err"
gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.supportInformation > "$CASE/support.txt" 2>&1
python3 -I -c 'import ast, re, sys; t = ast.literal_eval(open(sys.argv[1]).read().strip())[0]; print("\n".join(l for l in t.splitlines() if re.match(r"(OpenGL (vendor|renderer|version) string|Compositing Type|Driver):", l)))' "$CASE/support.txt" > "$CASE/renderer.txt" 2>&1
echo "capture 1 $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$CASE/marks.txt"
python3 $R/login-splash/shot.py Virtual-0 "$CASE/probe-1.png" >> "$CASE/probe-shots.jsonl" 2>> "$CASE/probe-shot-errors.txt"
sleep 1
python3 $R/login-splash/shot.py Virtual-0 "$CASE/probe-2.png" >> "$CASE/probe-shots.jsonl" 2>> "$CASE/probe-shot-errors.txt"
echo "probe $PROBE end $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$CASE/marks.txt"
for p in "${pids[@]}"; do kill -TERM "$p" 2> /dev/null; done
exit 0
