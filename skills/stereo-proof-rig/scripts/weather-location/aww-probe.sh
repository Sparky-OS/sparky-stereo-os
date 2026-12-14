#!/bin/bash
# SPDX-License-Identifier: MIT
# The DESKTOP_PROBE of the Advanced Weather Widget rows, inside the person's real Plasma session (login-splash/login.sh).
# WIDGET: author (the author's release, installed in the account by aww-user-setup.sh) or fork (the edition's package).
# STEP=awwsetup: the widget added to the desktop as a person adds one, then "Automatically detect location" and the
#   widget's own debug mode switched on in its settings (written through Plasma's scripting, as the settings page
#   writes them); the login's home then serves as CONFIG_SEED for the rows: the widget starts with detection on.
# STEP=awwrow (default): the seeded widget starts and detects. Once a second for PROBE_SECONDS the widget's settings are
#   read through Plasma's scripting (latitude, longitude, locationName), each change kept with its time
#   (config-trace.tsv); a capture at each second named in SHOT_AT and at the end; every text the shell shows through
#   AT-SPI; the widget's own log lines from the session's log.
set -u
P=$CASE/probe; mkdir -p "$P"
qdbus=/usr/lib/qt6/bin/qdbus
script() { "$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }
case "${WIDGET:-fork}" in
author) id=org.kde.plasma.advanced-weather-widget ;;
fork) id=org.kde.plasma.stereo-advanced-weather-widget ;;
*) echo "aww-probe: WIDGET is author or fork" > "$P/error.txt"; exit 2 ;;
esac
for _ in $(seq 100); do script 'print(desktops().length)' > "$P/ready.txt" 2>&1 && break; sleep 0.2; done
date -u +%FT%T.%3NZ > "$P/t0.txt"
t0=$(date +%s.%N)
if [ "${STEP:-awwrow}" = awwsetup ]; then
	script 'var d = desktops()[0]; var w = d.addWidget("'"$id"'", 560, 120, 760, 600);
w.currentConfigGroup = ["General"]; w.writeConfig("autoDetectLocation", true); w.writeConfig("debugMode", true); w.reloadConfig();
print("desktop " + w.id + " " + w.type);' > "$P/added.txt" 2>&1
	sleep 4
	cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$P/appletsrc.txt" 2>/dev/null
	exit 0
fi
read_cfg='var ws = desktops()[0].widgets("'"$id"'"); if (ws.length == 0) { print("none"); } else { var w = ws[0];
w.currentConfigGroup = ["General"]; print([w.readConfig("latitude"), w.readConfig("longitude"), w.readConfig("locationName"),
w.readConfig("autoDetectLocation"), w.readConfig("countryCode")].join("\t")); }'
printf 'seconds\tlatitude\tlongitude\tlocationName\tautoDetectLocation\tcountryCode\n' > "$P/config-trace.tsv"
last=""
shot_list=${SHOT_AT:-}
shots=" ${shot_list//,/ } "
end=${PROBE_SECONDS:-60}
for second in $(seq 0 "$end"); do
	now=$(script "$read_cfg" 2>&1 | tr -d '\r')
	if [ "$now" != "$last" ]; then
		printf '%s\t%s\n' "$(python3 -c "import time; print(round(time.time() - $t0, 1))")" "$now" >> "$P/config-trace.tsv"
		last=$now
	fi
	case "$shots" in *" $second "*)
		python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/screen-${second}s.png" >> "$P/shot.json" 2>> "$P/shot-errors.txt" ;;
	esac
	sleep "$(python3 -c "import time; print(max(0.0, $t0 + $second + 1 - time.time()))")"
done
date -u +%FT%T.%3NZ > "$P/t1.txt"
python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/screen.png" >> "$P/shot.json" 2>> "$P/shot-errors.txt"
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
cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$P/appletsrc.txt" 2>/dev/null
grep -a -E 'Advanced Weather Widget - (Location|Startup)|qt.positioning|geoclue|GeoClue|ipwho|nominatim|Nominatim' "$CASE/session.log" > "$P/widget-location-log.txt" 2>/dev/null
exit 0
