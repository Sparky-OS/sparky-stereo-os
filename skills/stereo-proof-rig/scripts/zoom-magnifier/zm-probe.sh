#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# A DESKTOP_PROBE for ../login-splash/login.sh (row 824): once the Plasma desktop is up, Zoom or the Magnifier (enabled before the login by
# zm-setup.sh) is driven through its own global shortcuts and the pointer through KWin's fake input, and every output is captured
# at each step. captures.jsonl lists each capture with its zoom, the pointer and the output; zm_levels.py measures them.
# Env (from run-row.sh through ../login-splash/run-case.sh, which mounts the scripts folder at /rig-scripts): CASE, PROBE, W, H,
# SCALE, OUTPUTS, EFFECT; /rig-bin holds fakeinput (../build-fakeinput.sh). Helpers: ../kwin_script.py, ../kwin_windows.py,
# ../caption-overlay/rig_clients.py.
# Cases:
#   zoom       three windows side by side (two of the pile, the active one) and a notification: 1x, then 2x and 4x with the
#              pointer between the windows (P1), on the notification (P2) and on the panel's left part (P3), and P1 moved 20 right
#   zoom-menu  a menu and its sub-menu open over the active window: 1x, 2x, 4x with the pointer on the menu's left side
#   zoom-film  a full side by side film, marked, in mpv, one layer behind the active window: 1x and 2x with the pointer on the
#              player's left side
#   mag        the same three windows: the Magnifier at 2x and 4x with the pointer on the right side of the window beneath the
#              active one (the glass over that window's edge), moved 20 to the right, and on the active window's left side
#   2d-zoom, 2d-mag   zoom and mag's captures at P1 (2x) on an output that does not show 3D
#   mixed-zoom, mixed-mag   a 3D output and a 2D output beside it: the effect at 2x with the pointer on the 2D output, then on the 3D one
#   beside-zoom   the same two outputs, the three windows and two more of the pile: a magenta one near the 3D output's right side
#              and a cyan one across both outputs; 1x, then 2x and 4x with the pointer on the 3D output (P1: the 2D output shows
#              the magenta window and, at 2x, the cyan one) and on the 2D output (PB: the 3D output shows the cyan window whole)
set -u
export WAYLAND_DISPLAY=wayland-0 QT_QPA_PLATFORM=wayland
R=/rig-scripts
log=$CASE/session.log
N=${OUTPUTS:-1}
read -r lw lh <<< "$(python3 -c "s=float('${SCALE:-1}'); print(round($W/s), round($H/s))")"
pids=()
start() { "$@" >> "$CASE/clients.log" 2>&1 & pids+=($!); }
px() { python3 -c "print(round($1 * $2))"; }
# the pointer: one fakeinput connected for the whole probe (KWin's fake pointer lives while its client does)
mkfifo "$XDG_RUNTIME_DIR/fi-in"
: > "$XDG_RUNTIME_DIR/fi-ack"
/rig-bin/fakeinput --serve "$XDG_RUNTIME_DIR/fi-in" "$XDG_RUNTIME_DIR/fi-ack" >> "$CASE/clients.log" 2>&1 &
fi_pid=$!
exec 7> "$XDG_RUNTIME_DIR/fi-in"
pointer_x=0; pointer_y=0
pointer() {
	pointer_x=$1; pointer_y=$2
	local before
	before=$(wc -l < "$XDG_RUNTIME_DIR/fi-ack")
	echo "m:$1,$2 s:150" >&7
	for _ in $(seq 50); do [ "$(wc -l < "$XDG_RUNTIME_DIR/fi-ack")" -gt "$before" ] && break; sleep 0.1; done
	sleep 0.6
}
place_js() {
	local js="var ws = workspace.stackingOrder; var g = {};" x y w h
	while [ $# -ge 5 ]; do
		read -r x y w h <<< "$(python3 -c "print(round($lw*$2), round($lh*$3), round($lw*$4), round($lh*$5))")"
		js+="g['$1'] = {x: $x, y: $y, width: $w, height: $h};"
		shift 5
	done
	js+="for (var i = 0; i < ws.length; i++) { var c = ws[i]; if (g[c.caption]) { c.frameGeometry = g[c.caption]; } }"
	js+="for (var i = 0; i < ws.length; i++) { if (ws[i].caption == '${ACTIVE:-rig-active}') { workspace.activeWindow = ws[i]; } }"
	python3 $R/kwin_script.py "$log" "$js" >> "$CASE/clients.log" 2>&1
}
shortcut() {
	gdbus call --session --dest org.kde.kglobalaccel --object-path /component/kwin --method org.kde.kglobalaccel.Component.invokeShortcut "$1" >> "$CASE/clients.log" 2>&1
	sleep 1.2
}
zoom=1
shot() {
	# shot TAG: every output, with what was asked of the effect
	local o
	for o in $(seq 0 $((N - 1))); do
		python3 $R/login-splash/shot.py Virtual-$o "$CASE/$1-Virtual-$o.png" >> "$CASE/probe-shots.jsonl" 2>> "$CASE/probe-shot-errors.txt"
		python3 -I -c 'import json, sys; print(json.dumps({"tag": sys.argv[1], "output": "Virtual-" + sys.argv[2], "file": sys.argv[1] + "-Virtual-" + sys.argv[2] + ".png", "zoom": float(sys.argv[3]), "pointer": [int(sys.argv[4]), int(sys.argv[5])], "effect": sys.argv[6], "utc": sys.argv[7]}))' \
			"$1" "$o" "$zoom" "$pointer_x" "$pointer_y" "${EFFECT:-zoom}" "$(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$CASE/captures.jsonl"
	done
}
windows() {
	python3 $R/kwin_windows.py "$log" > "$CASE/windows-$1.json" 2> "$CASE/windows-$1.err"
}
three() {
	start python3 $R/caption-overlay/rig_clients.py window rig-inactive-1 0 0 255 400 300
	sleep 1.5
	start python3 $R/caption-overlay/rig_clients.py window rig-inactive-2 255 140 0 400 300
	sleep 1.5
	start python3 $R/caption-overlay/rig_clients.py window rig-active 0 200 0 400 300
	sleep 2
	place_js rig-inactive-1 0.28 0.30 0.16 0.30 rig-inactive-2 0.08 0.12 0.12 0.15 rig-active 0.56 0.30 0.16 0.30
	sleep 1.5
}
# P1 between the window beneath (its right side at 0.44) and the active one (its left side at 0.56); the glass's point, the window
# beneath's right side
p1x=$(px "$lw" 0.50); p1y=$(px "$lh" 0.45)
gx=$(px "$lw" 0.44); gy=$(px "$lh" 0.45)
# P3 on the panel's left part, where its own icons are (its middle is translucent over the wallpaper)
p3x=$(px "$lw" 0.08)
# the active window's left side, for the glass over a window at the screen's level
ax=$(px "$lw" 0.56)
echo "probe $PROBE start $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$CASE/marks.txt"
case $PROBE in
zoom)
	three
	notify-send -t 600000 -a "Row 824 rig" "A notification of the rig" "Zoom keeps every level as far apart as at 1x." >> "$CASE/clients.log" 2>&1
	sleep 3
	windows scene
	pointer "$p1x" "$p1y"; shot z1-p1
	for step in 2 4; do
		shortcut view_zoom_in; zoom=$step
		pointer "$p1x" "$p1y"; shot "z$step-p1"
		pointer $((p1x + 20)) "$p1y"; shot "z$step-p1r"
		read -r nx ny <<< "$(python3 -I -c 'import json, sys; w = [w for w in json.load(open(sys.argv[1]))["windows"] if w.get("notif")]; f = w[0]["fg"] if w else [0, 0, 0, 0]; print(round(f[0]), round(f[1] + f[3] / 2))' "$CASE/windows-scene.json")"
		pointer "$nx" "$ny"; shot "z$step-p2"
		pointer "$p3x" $((lh - 10)); shot "z$step-p3"
	done ;;
zoom-menu)
	start python3 $R/caption-overlay/rig_clients.py menu rig-active 0 200 0 400 300
	sleep 1.5
	place_js rig-active 0.20 0.20 0.60 0.60
	sleep 1
	pointer $((lw / 2)) $((lh / 2)); echo "b:272 s:300" >&7; sleep 3
	windows scene
	# the menu's left side on its "more" item (the sub-menu opens 40 below the menu's top, beside that item: a pointer on any other
	# item of the menu makes Qt close the sub-menu), and the sub-menu's right side
	read -r mx my sx sy <<< "$(python3 -I -c 'import json, sys; w = [w for w in json.load(open(sys.argv[1]))["windows"] if w.get("caption") != "rig-active" and (w.get("menu") or w.get("popup"))]; w.sort(key=lambda w: w["fg"][0]); f = w[0]["fg"] if w else [0, 0, 0, 0]; g = w[1]["fg"] if len(w) > 1 else f; print(round(f[0] + 4), round(g[1] + 60), round(g[0] + g[2] - 4), round(g[1] + 20))' "$CASE/windows-scene.json")"
	pointer "$mx" "$my"; shot z1-menu
	shortcut view_zoom_in; zoom=2
	pointer "$mx" "$my"; shot z2-menu
	pointer "$sx" "$sy"; shot z2-sub
	shortcut view_zoom_in; zoom=4
	pointer "$sx" "$sy"; shot z4-sub
	pointer "$mx" "$my"; shot z4-menu ;;
zoom-film)
	ffmpeg -hide_banner -loglevel error -f lavfi -i 'color=c=red:s=960x540:r=25:d=10' -f lavfi -i 'color=c=blue:s=960x540:r=25:d=10' \
		-filter_complex '[0:v][1:v]hstack[v]' -map '[v]' -c:v libx264 -crf 18 -pix_fmt yuv420p \
		-metadata:s:v:0 stereo_mode=left_right "$XDG_RUNTIME_DIR/film.mkv" >> "$CASE/clients.log" 2>&1
	start mpv --no-config --no-audio --gpu-sw=yes --title=rig-player --start=3 --pause --osd-level=0 "$XDG_RUNTIME_DIR/film.mkv"
	sleep 4
	# another window is the active one, so the player stands one layer behind the screen, a level the zoom could multiply
	start python3 $R/caption-overlay/rig_clients.py window rig-active 0 200 0 400 300
	sleep 2
	place_js rig-player 0.30 0.30 0.40 0.40 rig-active 0.76 0.08 0.18 0.18
	sleep 2
	windows scene
	fx=$(px "$lw" 0.30); fy=$(px "$lh" 0.50)
	pointer "$fx" "$fy"; shot z1-film
	shortcut view_zoom_in; zoom=2
	pointer "$fx" "$fy"; shot z2-film ;;
mag)
	three
	windows scene
	pointer "$gx" "$gy"
	shortcut view_actual_size; zoom=2
	pointer "$gx" "$gy"; shot m2
	pointer $((gx + 20)) "$gy"; shot m2r
	pointer "$ax" "$gy"; shot m2a
	shortcut view_zoom_in; zoom=4
	pointer "$gx" "$gy"; shot m4
	pointer "$ax" "$gy"; shot m4a ;;
2d-zoom|mixed-zoom)
	three
	windows scene
	if [ "$PROBE" = mixed-zoom ]; then
		# the second output, the 2D one, is right of the first
		pointer $((lw + lw / 2)) $((lh / 2)); shortcut view_zoom_in; zoom=2
		pointer $((lw + lw / 2)) $((lh / 2)); shot z2-on2d
		pointer "$p1x" "$p1y"; shot z2-p1
	else
		pointer "$p1x" "$p1y"; shortcut view_zoom_in; zoom=2
		pointer "$p1x" "$p1y"; shot z2-p1
	fi ;;
beside-zoom)
	three
	start python3 $R/caption-overlay/rig_clients.py window rig-edge 255 0 255 400 300
	sleep 1.5
	start python3 $R/caption-overlay/rig_clients.py window rig-across 0 255 255 400 300
	sleep 2
	# the active window raised again over the two new ones, which stand in the pile behind it
	place_js rig-inactive-1 0.28 0.30 0.16 0.30 rig-inactive-2 0.08 0.12 0.12 0.15 rig-active 0.56 0.30 0.16 0.30 \
		rig-edge 0.78 0.38 0.08 0.16 rig-across 0.94 0.40 0.1225 0.18
	sleep 1.5
	windows scene
	pbx=$(px "$lw" 1.1458); pby=$((lh / 2))
	pointer "$p1x" "$p1y"; shot z1-p1
	for step in 2 4; do
		shortcut view_zoom_in; zoom=$step
		pointer "$p1x" "$p1y"; shot "z$step-p1"
		pointer "$pbx" "$pby"; shot "z$step-pb"
	done ;;
2d-mag|mixed-mag)
	three
	windows scene
	if [ "$PROBE" = mixed-mag ]; then
		pointer $((lw + lw / 2)) $((lh / 2)); shortcut view_actual_size; zoom=2
		pointer $((lw + lw / 2)) $((lh / 2)); shot m2-on2d
		pointer "$gx" "$gy"; shot m2
	else
		pointer "$gx" "$gy"; shortcut view_actual_size; zoom=2
		pointer "$gx" "$gy"; shot m2
	fi ;;
*)
	echo "unknown PROBE $PROBE" >> "$CASE/clients.log"; exit 2 ;;
esac
gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.supportInformation > "$CASE/support.txt" 2>&1
python3 -I -c 'import ast, re, sys; t = ast.literal_eval(open(sys.argv[1]).read().strip())[0]; print("\n".join(l for l in t.splitlines() if re.match(r"(OpenGL (vendor|renderer|version) string|Compositing Type|Driver):", l)))' "$CASE/support.txt" > "$CASE/renderer.txt" 2>&1
grep -E 'Loaded effects|zoom|magnifier' "$CASE/support.txt" | head -n 5 > "$CASE/effects.txt" 2>&1
echo "probe $PROBE end $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$CASE/marks.txt"
exec 7>&-
for p in "${pids[@]}" "$fi_pid"; do kill -TERM "$p" 2> /dev/null; done
exit 0
