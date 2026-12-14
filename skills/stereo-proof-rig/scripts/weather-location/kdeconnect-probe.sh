#!/bin/bash
# SPDX-License-Identifier: MIT
# The DESKTOP_PROBE of a KDE Connect geolocation login (case.sh with GEO_SOURCES=nmea-kdeconnect): inside the person's
# real Plasma session, the stand-in phones pair and share (kdeconnect-lib.sh, settings from /kdc/settings.sh mounted
# with RUN_MOUNTS: PHONES, PLAN, PAIR, PLUGIN, PREFERRED), then probe.sh's STEP=place adds a Weather Report with no place
# and waits for it to place itself; then a GeoClue client keeps the location in use while KDE Connect's page for the
# plugin is opened (kdeconnect-app --device ID --plugin-config kdeconnect_geolocation) and captured.
# Results in CASE/probe (probe.sh's) and CASE/probe/kdc: events, status, the phones' logs, kdc-page.png, kdc-texts.txt.
set -u
. /kdc/settings.sh
P=$CASE/probe/kdc
mkdir -p "$P"
. /rig/kdeconnect-lib.sh
# KDE Connect's daemon comes with the session's autostart; started here only if it has not come
if ! kdc_wait_daemon; then
	kdeconnectd > "$P/kdeconnectd.log" 2>&1 &
	KDC_PIDS+=($!)
	kdc_wait_daemon
fi
jline t "$(now)" event "daemon up" lang "${LANG:-}" > "$P/events.jsonl"
kdc_start_phones
kdc_pair
kdc_plugin
kdc_status_logger
kdc_snapshot before
# the Weather Report with no place, as a person adds one (probe.sh)
STEP=place WAIT="${WAIT:-60}" AFTER="${AFTER:-8}" bash /rig/probe.sh
# a program keeps the location in use (GeoClue's client), so KDE Connect's page shows the sharing
python3 -I /rig/gclue-watch.py "${PAGE_WATCH:-30}" > "$P/watch.jsonl" 2> "$P/watch.err" &
watch=$!
sleep 4
first=$(for n in "${!PHONE_ID[@]}"; do echo "$n"; done | sort | head -1)
# a program the probe starts on the desktop needs the session's display: the probe's own environment has none;
# AT-SPI names the program by its desktop name, kdeconnect.app
WAYLAND_DISPLAY=wayland-0 QT_QPA_PLATFORM=wayland kdeconnect-app --device "${PHONE_ID[$first]}" --plugin-config kdeconnect_geolocation \
	> "$P/kdeconnect-app.log" 2>&1 &
app=$!
atspi=/rig-scripts/variety-defaults/atspi.py
texts() {
	python3 /rig-scripts/system-monitor/atspi_dump.py kdeconnect.app "$P/$1-atspi.json" > "$P/$1-atspi.txt" 2>&1
	python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
seen = []
for o in d["objects"]:
    for k in ("name", "text"):
        v = (o.get(k) or "").strip()
        if v and o.get("showing") and v not in seen:
            seen.append(v)
open(sys.argv[2], "w").write("\n".join(seen) + "\n")' "$P/$1-atspi.json" "$P/$1-texts.txt" 2>> "$P/$1-atspi.txt"
}
python3 "$atspi" wait kdeconnect.app "label" "~Location sharing" 20 > /dev/null 2>&1
sleep "${PAGE_WAIT:-3}"
python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/kdc-page.png" > "$P/kdc-page.json" 2> "$P/kdc-page-errors.txt"
texts kdc-page
python3 "$atspi" tree kdeconnect.app > "$P/kdc-tree.txt" 2>&1
# KDE Connect's own settings page (the Geolocation group): the drawer's Settings, pressed as an assistive tool does
for role in "push button" "list item" "menu item" "button"; do
	python3 "$atspi" press kdeconnect.app "$role" Settings > "$P/kdc-press.txt" 2>&1 && break
done
python3 "$atspi" wait kdeconnect.app "label" "~Preferred GPS provider" 10 > /dev/null 2>&1
sleep 2
python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/kdc-settings.png" > "$P/kdc-settings.json" 2> "$P/kdc-settings-errors.txt"
texts kdc-settings
wait "$watch"
kill "$app" 2>/dev/null
kdc_snapshot after
"$qdbus" org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.gpsStatus > "$P/status-final.txt" 2>&1
kdc_stop
exit 0
