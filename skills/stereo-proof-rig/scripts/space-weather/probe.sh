#!/bin/bash
# SPDX-License-Identifier: MIT
# The space weather rows' DESKTOP_PROBE (queue row 857), inside the person's real Plasma session once the desktop is up:
# 1. the person's sparky-stereo-weatherrc (LOOK, PANEL_ICON, SHADE, SW_ENABLED, SW_SUN, SW_LEVEL, SW_METERED, SW_REFRESH), as the
#    Weather Icons page writes it;
# 2. the service run as its timer or "Update now" runs it (the rig has no systemd user instance), when FETCH=1 and the
#    service is installed; with UNMETER_AT=N the stand-in NetworkManager turns unmetered N seconds later and the service
#    runs again, as its next tick would; with METER_AFTER=1 it turns metered after the first download and "Update now" runs;
# 3. Weather Report on the desktop and in the panel with the row's public place chosen (the BBC stand-in answers for it);
# 4. after AFTER seconds a capture of the screen, every text plasmashell shows (AT-SPI), the service's cache and log.
# PAGE=1: the Weather Icons page opened (kcmshell6) after the capture and its texts read through AT-SPI; PAGE_ACTION=
# update-now presses its "Update now", switch-on ticks "Show the aurora over the weather widgets' place" and presses Apply,
# as a person does, then the page, the screen and the shell's texts are read again (PAGE_ACTION_WAIT seconds later).
# SYSTEMD=standin (default): the person's systemd played by fake-systemd.py on the session bus (the rig has no user
# instance): it runs the service on StartUnit and plays its timer, enabled at login (first run SD_LOGIN_START seconds
# after it starts, default 60 as OnStartupSec; then every SD_TICK, default 300 as OnUnitActiveSec); every call and run in
# systemd.jsonl. SYSTEMD=none: no systemd on the bus. OBSERVE=N: N more seconds before the end, to see what repeats.
# STALL=N: NOAA's stand-in answers after N seconds; the service is started in the background while the shell is asked
# once a second (shell-calls.txt: time, ok or FAILED, seconds), so the widget's own drawing is measured during the stall.
set -u
P=$CASE/probe; mkdir -p "$P"
qdbus=/usr/lib/qt6/bin/qdbus
script() { "$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }
for i in $(seq 100); do script 'print(desktops().length)' > "$P/ready.txt" 2>&1 && break; sleep 0.2; done
date -u +%FT%T.%3NZ > "$P/t0.txt"
{
	printf '[Weather]\nLook=%s\n' "$LOOK"
	[ -n "${PANEL_ICON:-}" ] && printf 'PanelIcon=%s\n' "$PANEL_ICON"
	[ -n "${SHADE:-}" ] && printf 'Shade=%s\n' "$SHADE"
	printf '[SpaceWeather]\n'
	[ -n "${SW_ENABLED:-}" ] && printf 'Enabled=%s\n' "$SW_ENABLED"
	[ -n "${SW_SUN:-}" ] && printf 'Sun=%s\n' "$SW_SUN"
	[ -n "${SW_LEVEL:-}" ] && printf 'Level=%s\n' "$SW_LEVEL"
	[ -n "${SW_METERED:-}" ] && printf 'Metered=%s\n' "$SW_METERED"
	[ -n "${SW_REFRESH:-}" ] && printf 'Refresh=%s\n' "$SW_REFRESH"
} > "$HOME/.config/sparky-stereo-weatherrc"
cp "$HOME/.config/sparky-stereo-weatherrc" "$P/weatherrc.txt"
SERVICE=$(sed -n "s/^ExecStart=//p" /usr/lib/systemd/user/sparky-stereo-spaceweather.service 2>/dev/null)
SERVICE=${SERVICE:-/nonexistent}
if [ "${SYSTEMD:-standin}" = standin ]; then
	exec_arg=(); [ -x "$SERVICE" ] && exec_arg=(--exec "$SERVICE" --journal "$P/service.txt")
	python3 -I /rig/fake-systemd.py "$P/systemd.jsonl" "${exec_arg[@]}" --login-start "${SD_LOGIN_START:-60}" \
		--tick "${SD_TICK:-300}" > "$P/fake-systemd.log" 2>&1 &
	for i in $(seq 50); do grep -q '"ready"' "$P/systemd.jsonl" 2> /dev/null && break; sleep 0.1; done
fi
fetch() { if [ -x "$SERVICE" ]; then "$SERVICE" "$@" >> "$P/service.txt" 2>&1; echo "exit $? at $(date -u +%T)" >> "$P/service.txt"; else echo "not installed" >> "$P/service.txt"; fi; }
if [ "${FETCH:-1}" = 1 ] && [ -z "${STALL:-}" ]; then fetch --now; fi
# METER_AFTER=1: data first, then the connection turns metered and "Update now" runs: the held state over dated data
if [ -n "${METER_AFTER:-}" ]; then
	echo metered > /run/sw857/nm; sleep 1
	fetch --now
fi
if [ -n "${UNMETER_AT:-}" ]; then
	sleep "$UNMETER_AT"; echo unmetered > /run/sw857/nm; sleep 1
	# the next tick of the timer: nothing asked for, the downloads were due
	python3 - "$HOME/.cache/sparky-stereo-spaceweather/state.json" <<'PY'
import json, sys
p = sys.argv[1]
try:
    d = json.load(open(p))
except OSError:
    d = {}
d.pop('next', None)
json.dump(d, open(p, 'w'))
PY
	fetch
fi
case "$PLACE" in
tromso) name='Tromsø' ;; reykjavik) name='Reykjavík' ;; brasilia) name='Brasília' ;; ushuaia) name='Ushuaia' ;; *) name=$PLACE ;;
esac
script 'function set(w) { w.currentConfigGroup = ["WeatherStation"]; w.writeConfig("provider", "bbcukmet");
w.writeConfig("placeInfo", "'"$name"'|sw857-'"$PLACE"'"); w.writeConfig("placeDisplayName", "'"$name"'"); w.writeConfig("automaticLocation", false); w.reloadConfig(); }
var d = desktops()[0]; var w = d.addWidget("org.kde.plasma.weather", 560, 120, 520, 420); set(w); print("desktop " + w.id);
var p = panels()[0]; var v = p.addWidget("org.kde.plasma.weather"); set(v); print("panel " + v.id);' > "$P/added.txt" 2>&1
if [ -n "${STALL:-}" ]; then
	sleep 6
	echo "slow:$STALL" > /run/sw857/mode
	fetch --now &
	f=$!
	for i in $(seq $(( STALL + 5 ))); do
		t=$(date +%s.%N)
		if timeout 3 "$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(1)' > /dev/null 2>&1; then r=ok; else r=FAILED; fi
		printf '%s %s %.3f\n' "$(date -u +%T)" "$r" "$(python3 -c "import time; print(time.time() - $t)")" >> "$P/shell-calls.txt"
		sleep 1
	done
	wait $f
fi
sleep "${AFTER:-8}"
date -u +%FT%T.%3NZ > "$P/t1.txt"
python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/screen.png" > "$P/shot.json" 2> "$P/shot-errors.txt"
python3 /rig-scripts/system-monitor/atspi_dump.py plasmashell "$P/atspi.json" > "$P/atspi.txt" 2>&1
python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
seen = []
for o in d["objects"]:
    for k in ("name", "text"):
        v = (o.get(k) or "").strip()
        if v and o.get("showing") and v not in seen:
            seen.append(v)
open(sys.argv[2], "w").write("\n".join(seen) + "\n")' "$P/atspi.json" "$P/texts.txt" 2>> "$P/atspi.txt"
script 'var out = []; var all = desktops().concat(panels()); for (var i = 0; i < all.length; ++i) { var ws = all[i].widgets("org.kde.plasma.weather"); for (var j = 0; j < ws.length; ++j) { var g = ws[j].geometry; out.push(all[i].formFactor + " " + ws[j].id + " " + g.x + "," + g.y + " " + g.width + "x" + g.height); } } print(out.join("\n"));' > "$P/widgets.txt" 2>&1
script 'var p = panels()[0]; print(p.location + " " + p.height);' > "$P/panel.txt" 2>&1
# which card drew: KWin's own renderer lines
"$qdbus" org.kde.KWin /KWin org.kde.KWin.supportInformation 2>/dev/null | grep -i -E '^(OpenGL (vendor|renderer|version) string|Compositing Type|Platform)' > "$P/kwin-renderer.txt"
# HOVER=1: the panel icon's loop. The pointer rests on an empty stretch of the panel, moves onto the icon (HOVER_AT, logical pixels)
# without a button, stays HOVER_MS and leaves; two captures at rest, six during the hover, the tooltip's texts, one after.
# Needs /rig-bin/fakeinput (../build-fakeinput.sh) and one connected client for the whole hover.
if [ "${HOVER:-0}" = 1 ] && [ -x /rig-bin/fakeinput ]; then
	read -r hx hy <<< "${HOVER_AT:-1891 1052}"
	shot() { echo "$1 start $(date -u +%T.%3N)" >> "$P/hover-times.txt"; python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/$1.png" >> "$P/hover-shots.jsonl" 2>> "$P/shot-errors.txt"; echo "$1 end $(date -u +%T.%3N)" >> "$P/hover-times.txt"; }
	echo "input start $(date -u +%T.%3N)" > "$P/hover-times.txt"
	# the resting point is an empty stretch of the panel (the clock beside the icon opens a tooltip of its own)
	WAYLAND_DISPLAY=wayland-0 /rig-bin/fakeinput "m:$((hx - 900)),$hy" s:3000 "m:$hx,$hy" "s:${HOVER_MS:-8000}" "m:$((hx - 900)),$hy" s:2500 > "$P/hover-input.txt" 2>&1 &
	h=$!
	sleep 0.4; shot rest-1; sleep 0.2; shot rest-2
	sleep 2.8
	for k in 1 2 3 4 5 6; do shot "hover-$k"; sleep 0.3; done
	python3 /rig-scripts/system-monitor/atspi_dump.py plasmashell "$P/hover-atspi.json" > "$P/hover-atspi.txt" 2>&1
	python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
seen = []
for o in d["objects"]:
    for k in ("name", "text"):
        v = (o.get(k) or "").strip()
        if v and o.get("showing") and v not in seen:
            seen.append(v)
open(sys.argv[2], "w").write("\n".join(seen) + "\n")' "$P/hover-atspi.json" "$P/hover-texts.txt" 2>> "$P/hover-atspi.txt"
	wait "$h"
	shot leave
fi
# PAGE=1: the Weather Icons page opened as a person opens it, its texts read through AT-SPI
if [ "${PAGE:-0}" = 1 ]; then
	WAYLAND_DISPLAY=wayland-0 QT_QPA_PLATFORM=wayland kcmshell6 kcm_sparkystereo_weather > "$P/page.log" 2>&1 &
	k=$!
	sleep "${PAGE_WAIT:-8}"
	python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/page.png" >> "$P/shot.json" 2>> "$P/shot-errors.txt"
	python3 /rig-scripts/system-monitor/atspi_dump.py kcmshell6 "$P/page-atspi.json" > "$P/page-atspi.txt" 2>&1
	python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
seen = []
for o in d["objects"]:
    for k in ("name", "text"):
        v = (o.get(k) or "").strip()
        if v and v not in seen:
            seen.append(v)
open(sys.argv[2], "w").write("\n".join(seen) + "\n")' "$P/page-atspi.json" "$P/page-texts.txt" 2>> "$P/page-atspi.txt"
	if [ -n "${PAGE_ACTION:-}" ]; then
		A=/rig-scripts/variety-defaults/atspi.py
		date -u +%FT%T.%3NZ > "$P/action-t0.txt"
		case "$PAGE_ACTION" in
		update-now) python3 "$A" press kcmshell6 button "Update now" > "$P/action.txt" 2>&1; echo "pressed Update now: $?" >> "$P/action.txt" ;;
		switch-on)
			python3 "$A" press kcmshell6 "check box" "Show the aurora over the weather widgets' place" > "$P/action.txt" 2>&1
			echo "ticked the aurora: $?" >> "$P/action.txt"; sleep 1
			python3 "$A" press kcmshell6 button Apply >> "$P/action.txt" 2>&1; echo "pressed Apply: $?" >> "$P/action.txt" ;;
		esac
		sleep "${PAGE_ACTION_WAIT:-10}"
		python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/page-after.png" >> "$P/shot.json" 2>> "$P/shot-errors.txt"
		python3 /rig-scripts/system-monitor/atspi_dump.py kcmshell6 "$P/page-atspi-after.json" > "$P/page-atspi-after.txt" 2>&1
		python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
seen = []
for o in d["objects"]:
    for k in ("name", "text"):
        v = (o.get(k) or "").strip()
        if v and v not in seen:
            seen.append(v)
open(sys.argv[2], "w").write("\n".join(seen) + "\n")' "$P/page-atspi-after.json" "$P/page-texts-after.txt" 2>> "$P/page-atspi-after.txt"
	fi
	kill "$k" 2>/dev/null
	if [ -n "${PAGE_ACTION:-}" ]; then
		# the page closed, the widgets as the person sees them now
		sleep 1.5
		python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/screen-after.png" >> "$P/shot.json" 2>> "$P/shot-errors.txt"
		date -u +%FT%T.%3NZ > "$P/t2.txt"
	fi
fi
sleep "${OBSERVE:-0}"
cp -r "$HOME/.cache/sparky-stereo-spaceweather" "$P/cache" 2>/dev/null
cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$P/appletsrc.txt" 2>/dev/null
# the probe reached its end: case.sh tells a finished row from one stopped on the way
date -u +%FT%T.%3NZ > "$P/done.txt"
exit 0
