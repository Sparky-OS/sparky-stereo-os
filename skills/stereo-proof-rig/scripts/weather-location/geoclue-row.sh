#!/bin/bash
# SPDX-License-Identifier: MIT
# One GeoClue row without a desktop, as root in a rig container: GeoClue with the row's source (geo-sources.sh), then a
# client as the person (uid 1000): gclue-watch.py for WATCH seconds at LEVEL (8 exact, 4 city), and GeoClue's own demo
# client where-am-i when WHEREAMI=1. Env: GEO, STATIC_PLACE, PLAN, STANDINS, AGENT (default none here: no agent needed),
# WATCH (seconds, default 40), LEVEL (default 8), DESKTOP_ID (default geoclue-demo-agent), OUT (/case),
# NOAGENT=1 (GeoClue's demo agent is not started: every client is held waiting for an agent).
set -uo pipefail
export OUT=${OUT:-/case} GEO=${GEO_SOURCES:-${GEO:-none}}
mkdir -p "$OUT/sys"
trap 'chown -R 1000:1000 "$OUT"' EXIT
# NO_QT_GEOCLUE2=1: a system without Qt Positioning's GeoClue 2 plugin (only its nmea and positionpoll plugins left)
if [ "${NO_QT_GEOCLUE2:-0}" = 1 ]; then rm -f /usr/lib/x86_64-linux-gnu/qt6/plugins/position/libqtposition_geoclue2.so; fi
. /rig/geo-sources.sh
geo_sources_start || exit 2
chown -R 1000:1000 "$OUT"
if [ "${NOAGENT:-0}" != 1 ]; then
	# GeoClue answers a client only once an agent of the client's user has registered; its demo agent (on Debian's
	# whitelist) does that for the person, as the session's autostart does at a login
	setpriv --reuid=1000 --regid=1000 --clear-groups --reset-env -- env PATH=/usr/bin:/bin HOME=/tmp \
		dbus-run-session -- /usr/libexec/geoclue-2.0/demos/agent > "$OUT/sys/agent.log" 2>&1 &
	for _ in $(seq 100); do grep -q "New agent for user ID '1000'" "$OUT/sys/geoclue.log" 2>/dev/null && break; sleep 0.1; done
fi
status=0
[ "${WATCH:-40}" = 0 ] || setpriv --reuid=1000 --regid=1000 --clear-groups --reset-env -- env PATH=/usr/bin:/bin HOME=/tmp \
	python3 -I /rig/gclue-watch.py "${WATCH:-40}" --level "${LEVEL:-8}" --desktop-id "${DESKTOP_ID:-geoclue-demo-agent}" \
	> "$OUT/watch.jsonl" 2> "$OUT/watch.err" || status=$?
if [ -n "${QML_PROBE:-}" ]; then
	# QML_PROBE="PLUGIN SECONDS [PARAMETER VALUE]": what a QML PositionSource gets (position-probe.qml)
	read -r -a probe <<< "${QML_PROBE//_/ }"
	setpriv --reuid=1000 --regid=1000 --clear-groups --reset-env -- env PATH=/usr/bin:/bin HOME=/tmp \
		QT_QPA_PLATFORM=offscreen QT_LOGGING_RULES='qt.positioning.*.debug=true' \
		timeout 120 /usr/lib/qt6/bin/qml /rig/position-probe.qml -- "${probe[@]}" > "$OUT/qml-probe.txt" 2>&1
	echo "qml exit $?" >> "$OUT/qml-probe.txt"
fi
if [ "${WHEREAMI:-0}" = 1 ]; then
	# where-am-i: GeoClue's demo client (geoclue-2-demo); -t seconds to wait, -a the accuracy level
	setpriv --reuid=1000 --regid=1000 --clear-groups --reset-env -- env PATH=/usr/bin:/bin HOME=/tmp \
		timeout 30 /usr/libexec/geoclue-2.0/demos/where-am-i -t 12 -a "${LEVEL:-8}" > "$OUT/where-am-i.txt" 2>&1
	echo "where-am-i exit $?" >> "$OUT/where-am-i.txt"
fi
sleep 1
cp /etc/hosts "$OUT/sys/hosts.txt"
chown -R 1000:1000 "$OUT"
exit "$status"
