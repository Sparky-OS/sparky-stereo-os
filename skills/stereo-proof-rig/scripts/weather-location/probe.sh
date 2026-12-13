#!/bin/bash
# SPDX-License-Identifier: MIT
# The lane's DESKTOP_PROBE: runs inside the person's real Plasma session (login-splash/login.sh) once the desktop is up.
# STEP=place: a Weather Report widget added to the desktop and to the panel as a person adds one, with no place chosen.
# STEP=chosen: the same, with a place chosen by hand written as the settings page writes it (SEED names the place).
# STEP=seed: the account's own widgets as they are (an earlier login's home, CONFIG_SEED), nothing added.
# Then WAIT seconds (or until the widget has a place), a capture of the screen, every text plasmashell shows read through
# AT-SPI, the widgets' saved configuration.
set -u
P=$CASE/probe; mkdir -p "$P"
qdbus=/usr/lib/qt6/bin/qdbus
script() { "$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }
for i in $(seq 100); do script 'print(desktops().length)' > "$P/ready.txt" 2>&1 && break; sleep 0.2; done
date -u +%FT%T.%3NZ > "$P/t0.txt"
case "${STEP:-place}" in
place)
	script 'var d = desktops()[0]; var w = d.addWidget("org.kde.plasma.weather", 560, 120, 520, 420); print("desktop " + w.id);
var p = panels()[0]; var v = p.addWidget("org.kde.plasma.weather"); print("panel " + v.id);' > "$P/added.txt" 2>&1 ;;
chosen)
	script 'function set(w) { w.currentConfigGroup = ["WeatherStation"]; w.writeConfig("provider", "bbcukmet");
w.writeConfig("placeInfo", "London, Greater London, GB|2643743"); w.writeConfig("placeDisplayName", "London, Greater London, GB"); w.reloadConfig(); }
var d = desktops()[0]; var w = d.addWidget("org.kde.plasma.weather", 560, 120, 520, 420); set(w); print("desktop " + w.id);
var p = panels()[0]; var v = p.addWidget("org.kde.plasma.weather"); set(v); print("panel " + v.id);' > "$P/added.txt" 2>&1 ;;
seed) : ;;
esac
cfg=$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc
for i in $(seq $(( ${WAIT:-40} * 2 ))); do
	if [ "${STEP:-place}" = place ] && [ "$(grep -c '^placeInfo=.' "$cfg" 2>/dev/null)" -ge 2 ]; then break; fi
	sleep 0.5
done
# the forecast's own fetch after a place is set
sleep "${AFTER:-6}"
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
cp "$cfg" "$P/appletsrc.txt" 2>/dev/null
if [ -n "${PROBE_MORE:-}" ]; then bash "$PROBE_MORE"; fi
exit 0
