#!/bin/bash
# SPDX-License-Identifier: MIT
# session.sh: one rig session of row 1309 inside the rig image, as uid 1000, under dbus-run-session.
# KWin on two virtual outputs (Virtual-0 in its side-by-side 3D twin when MODE3D=1, Virtual-1 2D), the container's own
# PipeWire and WirePlumber, kactivitymanagerd, plasmashell with a panel of the task manager on each output, the three
# windows of wpclient (flat, area, whole) on Virtual-0, then the pointer rests on each task entry through KWin's fake
# input, as a person's does, and both eyes of the output are captured while the preview shows.
# Env: OUT (results), BIN (wpclient, fakeinput), TOOLS (capture.py, kwin_windows.py), MODE3D (1/0), W, H, HOVER_WAIT (s),
#      KPW_LIB (a folder whose libraries go first in LD_LIBRARY_PATH for plasmashell only, for a built KPipeWire), EXTRA_ENV,
#      WINREC=1 (a recording client on each window), SWITCHER=1 (KWin's switcher and overview captured),
#      OUTFRAME=1 (while a preview shows on the second output, one frame of that output's own picture).
# Continuation 2: SCALE (Virtual-0's scale, default 1), WALLPAPER=R,G,B (a plain colour wallpaper on every desktop),
#      TOPROW=1 puts every client in one row at the top (x 40 + n*360, y 40): only the wallpaper under the tooltip
#      CLIENTS (space-separated "MODE,NAME,WxH,EXE,FLAGS": wpclient copied to EXE, so windows of different EXE are
#      separate task entries; default the three windows), WPBIN (the folder of that wpclient), KWIN2_ENV (environment
#      of the session's KWin only, for the counter wlcount.so), HOVER=0 (no hover round), SCENARIOS (functions of
#      scenarios.sh run after the hover round, in order).
# Continuation 3: APPS (space-separated programs of the image started after CLIENTS, each a window with KWin's own
#      decoration, placed at 40,40), PLACES (more places, "NAME": [X, Y], separated by commas).
# Continuation 4: WINREC_ENV (the environment of winrec only).
set -uo pipefail
OUT=${OUT:?}; BIN=${BIN:?}; TOOLS=${TOOLS:?}
W=${W:-1920}; H=${H:-1080}; MODE3D=${MODE3D:-1}; HOVER_WAIT=${HOVER_WAIT:-3}
SCALE=${SCALE:-1}; WPBIN=${WPBIN:-$BIN}; HOVER=${HOVER:-1}; SCENARIOS=${SCENARIOS:-}
CLIENTS=${CLIENTS:-"flat,wp1309-flat,640x400,wpclient, area,wp1309-area,640x400,wpclient, whole,wp1309-whole,640x400,wpclient,"}
export SCALE
mkdir -p "$OUT"
log() { echo "$(date -u +%H:%M:%S.%N | cut -c1-12) $*" | tee -a "$OUT/session.log"; }
export XDG_RUNTIME_DIR=/tmp/xdg-$$; mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
export HOME=${HOME:-/home/person}
KC=$XDG_RUNTIME_DIR/kwin-config; PC=$XDG_RUNTIME_DIR/plasma-config; PD=$XDG_RUNTIME_DIR/plasma-data
mkdir -p "$KC" "$PC" "$PD" "$XDG_RUNTIME_DIR/plasma-cache"
printf '[Daemon]\nAutolock=false\nLockOnResume=false\nTimeout=0\n' > "$KC/kscreenlockerrc"; cp "$KC/kscreenlockerrc" "$PC/"
export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1
export PIPEWIRE_RUNTIME_DIR=$XDG_RUNTIME_DIR
# a copy of kwin_wayland drops its file capability (cap_sys_nice), which a container without SYS_NICE refuses to run
cp /usr/bin/kwin_wayland "$XDG_RUNTIME_DIR/kwin_wayland"
log "session start; MODE3D=$MODE3D; $(dpkg-query -W -f '${Package} ${Version}; ' kwin-wayland libkpipewire6 plasma-workspace plasma-desktop)"
pipewire > "$OUT/pipewire.log" 2>&1 & pw=$!; sleep 1.5
wireplumber > "$OUT/wireplumber.log" 2>&1 & wp=$!; sleep 1.5

startkwin() { # $1 socket, $2 log, $3 environment of this KWin only
	env XDG_CONFIG_HOME="$KC" KWIN_VIRTUAL_STEREO_MODES=1 ${EXTRA_ENV:-} ${3:-} "$XDG_RUNTIME_DIR/kwin_wayland" --virtual --socket="$1" --output-count 2 --width "$W" --height "$H" > "$2" 2>&1 &
	kw=$!
	for _ in $(seq 150); do [ -S "$XDG_RUNTIME_DIR/$1" ] && break; sleep 0.2; done
	for _ in $(seq 50); do WAYLAND_DISPLAY=$1 wayland-info > /dev/null 2>&1 && break; sleep 0.2; done
}
# phase 1: the 3D twin of Virtual-0 chosen as Display Settings chooses it, saved by KWin (stereo-proof-rig, stereo-output.sh)
startkwin setup "$OUT/kwin-setup.log"; sleep 1.5
WAYLAND_DISPLAY=setup kscreen-doctor -j > "$OUT/outputs-before.json" 2> /dev/null
args=$(python3 -I -c 'import json, sys
d = json.load(open(sys.argv[1])); o = sorted(d["outputs"], key=lambda o: o["name"]); a = []
if sys.argv[2] == "1":
    m = [m for m in o[0]["modes"] if m.get("stereo3D") == 1]
    if m: a.append("output.%s.mode.%s" % (o[0]["name"], m[0]["id"]))
scale = float(sys.argv[4])
if scale != 1: a.append("output.%s.scale.%s" % (o[0]["name"], sys.argv[4]))
a.append("output.%s.position.0,0" % o[0]["name"]); a.append("output.%s.position.%d,0" % (o[1]["name"], round(int(sys.argv[3]) / scale)))
a.append("output.%s.primary" % o[0]["name"])
print(" ".join(a))' "$OUT/outputs-before.json" "$MODE3D" "$W" "$SCALE")
log "kscreen-doctor $args"
WAYLAND_DISPLAY=setup kscreen-doctor $args > "$OUT/kscreen-doctor.log" 2>&1; sleep 2
WAYLAND_DISPLAY=setup kscreen-doctor -o 2> /dev/null | sed "s/\x1b\[[0-9;]*m//g" > "$OUT/outputs-setup.txt"
kill -TERM $kw; wait $kw 2> /dev/null; rm -f "$XDG_RUNTIME_DIR/setup" "$XDG_RUNTIME_DIR/setup.lock"
python3 -I -c 'import json, sys
p = sys.argv[1]; d = json.load(open(p)); n = 0
for sec in d:
    if sec["name"] == "outputs":
        for o in sec["data"]:
            if o.get("mode", {}).get("flags", 0) & 0x20000:
                o["otherStereoFormats"] = True; n += 1
json.dump(d, open(p, "w"), indent=1); print("3D twins saved:", n)' "$KC/kwinoutputconfig.json" | tee -a "$OUT/session.log"

# phase 2: the session
startkwin wl-1309 "$OUT/kwin.log" "${KWIN2_ENV:-}"; export WAYLAND_DISPLAY=wl-1309
log "kwin up"
WAYLAND_DISPLAY=wl-1309 kscreen-doctor -o 2> /dev/null | sed "s/\x1b\[[0-9;]*m//g" > "$OUT/outputs.txt"
penv=(XDG_CONFIG_HOME="$PC" XDG_DATA_HOME="$PD" XDG_CACHE_HOME="$XDG_RUNTIME_DIR/plasma-cache" QT_QPA_PLATFORM=wayland)
env "${penv[@]}" /usr/lib/x86_64-linux-gnu/libexec/kactivitymanagerd > "$OUT/kactivitymanagerd.log" 2>&1 & sleep 1
plib=(); [ -n "${KPW_LIB:-}" ] && plib=(LD_LIBRARY_PATH="$KPW_LIB")
env "${penv[@]}" "${plib[@]}" XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_SESSION_TYPE=wayland ${PLASMA_ENV:-} \
	plasmashell --no-respawn > "$OUT/plasmashell.log" 2>&1 & ps_pid=$!
for _ in $(seq 150); do qdbus6 org.kde.plasmashell /PlasmaShell > /dev/null 2>&1 && break; sleep 0.2; done
sleep 4
log "plasmashell up (pid $ps_pid); libkpipewire loaded: $(grep -o '/[^ ]*libKPipeWire.so[^ ]*' /proc/$ps_pid/maps | sort -u | tr '\n' ' ')"
# one panel with the task manager on each output, no launchers, not floating
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
panels().forEach(function (p) { p.remove(); });
for (var s = 0; s < screenCount; ++s) {
  var p = new Panel("org.kde.panel");
  p.screen = s; p.location = "bottom"; p.height = 48; p.floating = false;
  var t = p.addWidget("org.kde.plasma.icontasks");
  t.currentConfigGroup = ["General"]; t.writeConfig("launchers", ""); t.writeConfig("showOnlyCurrentScreen", false);
  print("panel " + p.id + " screen " + p.screen);
}' > "$OUT/panels.txt" 2>&1
if [ -n "${WALLPAPER:-}" ]; then
	qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
desktops().forEach(function (d) { d.wallpaperPlugin = "org.kde.color"; d.currentConfigGroup = ["Wallpaper", "org.kde.color", "General"]; d.writeConfig("Color", "'"$WALLPAPER"'"); });' >> "$OUT/panels.txt" 2>&1
fi
sleep 3
# the windows, in this order: the 2D program first (CLIENTS: MODE,NAME,WxH,EXE,FLAGS)
places='{"wp1309-flat": [40, 40], "wp1309-area": [700, 40], "wp1309-whole": [40, 480]'
n=0
for spec in $CLIENTS; do
	IFS=, read -r m name size exe flags <<< "$spec"
	exe=${exe:-wpclient}
	[ -x "$XDG_RUNTIME_DIR/$exe" ] || cp "$WPBIN/wpclient" "$XDG_RUNTIME_DIR/$exe"
	extra=(); [ "$name" = "wp1309-$m" ] || extra=(--name "$name")
	"$XDG_RUNTIME_DIR/$exe" --$m --window "$size" "${extra[@]}" ${flags//+/ } > "$OUT/client-$name.log" 2>&1 & echo $! > "$XDG_RUNTIME_DIR/client-$name.pid"
	if [ "${TOPROW:-0}" = 1 ]; then
		# every window in one row at the top, nothing of them under the tooltip (the scale rows)
		places="$places, \"$name\": [$((40 + n * 360)), 40]"
	else
		case $name in wp1309-flat|wp1309-area|wp1309-whole) ;; *) places="$places, \"$name\": [$((40 + (n % 3) * 620)), $((40 + (n / 3 % 2) * 440))]" ;; esac
	fi
	n=$((n + 1)); sleep 1.5
done
for app in ${APPS:-}; do
	env "${penv[@]}" "${plib[@]}" XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_SESSION_TYPE=wayland "$app" > "$OUT/app-$app.log" 2>&1 & echo $! > "$XDG_RUNTIME_DIR/client-app-$app.pid"
	places="$places, \"$app\": [40, 40]"; sleep 5
done
[ -n "${PLACES:-}" ] && places="$places, $PLACES"
python3 -I "$TOOLS/kwin_script.py" "$OUT/kwin.log" "
var at = $places};
workspace.windowList().forEach(function (w) { var a = at[String(w.resourceClass)]; if (a) { w.frameGeometry = {x: a[0], y: a[1], width: w.frameGeometry.width, height: w.frameGeometry.height}; } });" > /dev/null 2>&1
sleep 2
python3 -I "$TOOLS/kwin_windows.py" "$OUT/kwin.log" > "$OUT/windows-start.json" 2>> "$OUT/session.log"
if [ "${WINREC:-0}" = 1 ]; then
	# an ordinary recording client (bin/winrec, KPipeWire's PipeWireSourceStream in CPU memory) on each test window
	python3 -I -c 'import json, sys
for w in json.load(open(sys.argv[1]))["windows"] or []:
    if w["caption"].startswith("wp1309-"): print(w["caption"], w["id"])' "$OUT/windows-start.json" > "$XDG_RUNTIME_DIR/winrec.txt"
	while read -r cap id; do
		env WAYLAND_DISPLAY=wl-1309 QT_QPA_PLATFORM=wayland ${KPW_LIB:+LD_LIBRARY_PATH=$KPW_LIB} ${WINREC_ENV:-} timeout 25 "$BIN/winrec" "$id" 5 > "$OUT/winrec-$cap.txt" 2> "$OUT/winrec-$cap.log"
		log "winrec $cap rc=$? $(head -1 "$OUT/winrec-$cap.txt")"
	done < "$XDG_RUNTIME_DIR/winrec.txt"
fi
# the fake input client stays connected; one line of steps at a time
mkfifo "$XDG_RUNTIME_DIR/fi-in"; "$BIN/fakeinput" --serve "$XDG_RUNTIME_DIR/fi-in" "$OUT/fi-ack.txt" > "$OUT/fakeinput.log" 2>&1 & fi=$!
exec 7> "$XDG_RUNTIME_DIR/fi-in"
step() { echo "$*" >&7; sleep 0.3; }
step "m:900,300 s:200"
python3 -I "$TOOLS/capture.py" "$OUT/rest-3d.png" > /dev/null 2>> "$OUT/session.log"
# the task entries: from a capture of each panel, the columns that differ from the panel's empty background
for scr in 0 1; do
	python3 -I -c '
import json, sys, gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib
sys.path.insert(0, sys.argv[1]); import capture
info, px = capture.capture("CaptureScreen", (sys.argv[2],))
from PIL import Image; Image.fromarray(px, "RGB").save(sys.argv[3]); print(json.dumps({k: str(v) for k, v in info.items()}))' "$TOOLS" "Virtual-$scr" "$OUT/rest-screen$scr.png" > "$OUT/rest-screen$scr.json" 2>> "$OUT/session.log"
done
python3 -I "$TOOLS/../entries.py" "$OUT" > "$OUT/entries.json" 2>> "$OUT/session.log"
log "entries $(cat "$OUT/entries.json")"
python3 -I -c 'import json, sys
e = json.load(open(sys.argv[1]))
for scr in ("0", "1"):
    for i, x in enumerate(e.get(scr, [])):
        print(scr, i, x[0], x[1])' "$OUT/entries.json" > "$XDG_RUNTIME_DIR/hover.txt"
[ "$HOVER" = 1 ] || : > "$XDG_RUNTIME_DIR/hover-round.txt"
[ "$HOVER" = 1 ] && cp "$XDG_RUNTIME_DIR/hover.txt" "$XDG_RUNTIME_DIR/hover-round.txt"
while read -r scr i x y; do
	step "m:$x,$y"; sleep "$HOVER_WAIT"
	python3 -I -c '
import json, sys
sys.path.insert(0, sys.argv[1]); import capture
from PIL import Image
info, px = capture.capture("CaptureScreen", (sys.argv[2],))
Image.fromarray(px, "RGB").save(sys.argv[3]); print(json.dumps({k: str(v) for k, v in info.items()}))' "$TOOLS" "Virtual-$scr" "$OUT/hover-s$scr-e$i.png" > "$OUT/hover-s$scr-e$i.json" 2>> "$OUT/session.log"
	python3 -I "$TOOLS/kwin_windows.py" "$OUT/kwin.log" > "$OUT/hover-s$scr-e$i-windows.json" 2>> "$OUT/session.log"
	pw-dump > "$OUT/hover-s$scr-e$i-pw-dump.json" 2> /dev/null
	if [ "${OUTFRAME:-0}" = 1 ] && [ "$scr" = 1 ]; then
		# the 2D output's own picture (KWin's screencast of the output, one view), beside ScreenShot2's answer
		OUTPUT_NAME=Virtual-1 timeout 40 "$BIN/output-frame" "$OUT/hover-s$scr-e$i-output.ppm" 3 > "$OUT/hover-s$scr-e$i-output.json" 2>> "$OUT/session.log"
		log "output frame of Virtual-1 rc=$? $(cat "$OUT/hover-s$scr-e$i-output.json")"
	fi
	log "hovered screen $scr entry $i at $x,$y"
	step "m:900,300"; sleep 1.2
done < "$XDG_RUNTIME_DIR/hover-round.txt"
if [ -n "$SCENARIOS" ]; then
	. "$TOOLS/../scenarios.sh"
	for sc in $SCENARIOS; do log "scenario $sc start"; "sc_$sc"; log "scenario $sc end"; done
fi
if [ "${SWITCHER:-0}" = 1 ]; then
	# KWin's own window switcher (Alt+Tab held) and overview (Meta+W), each captured on the 3D output while shown
	cap0() { python3 -I -c '
import json, sys
sys.path.insert(0, sys.argv[1]); import capture
from PIL import Image
info, px = capture.capture("CaptureScreen", (sys.argv[2],))
Image.fromarray(px, "RGB").save(sys.argv[3]); print(json.dumps({k: str(v) for k, v in info.items()}))' "$TOOLS" Virtual-0 "$OUT/$1.png" > "$OUT/$1.json" 2>> "$OUT/session.log"; }
	step "m:900,300"; sleep 0.5
	step "kp:56"; step "k:15"; sleep 2; cap0 switcher; step "kr:56"; sleep 1.5
	log "window switcher captured"
	step "k:125+17"; sleep 2.5; cap0 overview; step "k:1"; sleep 1.5
	log "overview captured"
fi
pw-dump > "$OUT/pw-dump-end.json" 2> /dev/null
exec 7>&-
kill $fi 2> /dev/null
for f in "$XDG_RUNTIME_DIR"/client-*.pid; do kill "$(cat "$f")" 2> /dev/null; done
if kill -0 $ps_pid 2> /dev/null; then log "plasmashell still running at the end (pid $ps_pid)"; else wait $ps_pid; log "plasmashell had exited before the end, status $?"; fi
kill -0 $kw 2> /dev/null && log "kwin still running at the end" || log "kwin had exited before the end"
kill $ps_pid 2> /dev/null; sleep 2; kill $kw 2> /dev/null; sleep 1; kill $wp $pw 2> /dev/null
wait 2> /dev/null
log "session end"
