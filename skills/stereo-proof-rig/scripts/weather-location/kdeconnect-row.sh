#!/bin/bash
# SPDX-License-Identifier: MIT
# One KDE Connect geolocation row without a desktop, as root in a rig container (kdeconnect-case.sh): GeoClue with its
# network NMEA source and avahi-daemon (geo-sources.sh, GEO nmea-kdeconnect), the stand-in phones' addresses on the
# container's own veth, optionally another program on port 10110 first (PORT_TAKEN=1); then the person's session
# (kdeconnect-person.sh): KDE Connect's daemon, the stand-in phones, the pairing a person asks for, GeoClue's client.
# Env: as kdeconnect-person.sh; OUT (/case).
set -uo pipefail
# no inner ulimit -c: the container runs with --ulimit core=1, and a limit lowered to 0 here would let a crash reach the host's core helper
export OUT=${OUT:-/case} GEO=nmea-kdeconnect STANDIN_HOSTS=""
mkdir -p "$OUT/sys"
trap 'chown -R 1000:1000 "$OUT"' EXIT
. /rig/geo-sources.sh
geo_sources_start || exit 2
# FAR=1: the far end of the veth pair goes to the far consumer's network namespace (kdeconnect-case.sh), by its PID in
# this row's PID namespace, so it connects from an address that is not one of this computer's own
if [ "${FAR:-0}" = 1 ]; then
	touch "$OUT/sys/veth-ready"
	for _ in $(seq 300); do [ -s "$OUT/far/pid" ] && break; sleep 0.2; done
	ip link set ww796b netns "$(cat "$OUT/far/pid")" && touch "$OUT/far/link-moved"
	for _ in $(seq 100); do [ -e "$OUT/far/far-ready" ] && break; sleep 0.2; done
	ip -brief addr > "$OUT/sys/addresses-after-far.txt" 2>&1
fi
# NO_AVAHI=1: Avahi stopped before KDE Connect starts (GeoClue cannot find the service; the plugin cannot publish it)
if [ "${NO_AVAHI:-0}" = 1 ]; then
	avahi-daemon --kill > "$OUT/sys/avahi-kill.log" 2>&1
fi
if [ "${PORT_TAKEN:-0}" = 1 ]; then
	# another program on NMEA's port before KDE Connect starts (a GPS daemon, a second NMEA server)
	python3 -I -c 'import socket, time
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(("0.0.0.0", 10110)); s.listen(1)
open("/run/ww796/port-taken", "w").close(); time.sleep(100000)' > "$OUT/sys/port-taker.log" 2>&1 &
	taker=$!
	for _ in $(seq 50); do [ -e /run/ww796/port-taken ] && break; sleep 0.1; done
	echo "$taker" > /run/ww796/port-taker.pid
fi
# FREE_PORT_AT: the other program leaves the port that many seconds after the person's session starts
if [ -n "${FREE_PORT_AT:-}" ] && [ -s /run/ww796/port-taker.pid ]; then
	( sleep "$FREE_PORT_AT"; kill "$(cat /run/ww796/port-taker.pid)"; date -u +%FT%T.%3NZ > "$OUT/sys/port-freed.txt" ) &
fi
chown -R 1000:1000 "$OUT"
# a phone's own plan (PLAN_<NAME>) reaches the person's session too: setpriv --reset-env passes only what is named
plans=()
while IFS= read -r kv; do plans+=("$kv"); done < <(env | grep '^PLAN_[A-Za-z0-9_]*=' || true)
status=0
setpriv --reuid=1000 --regid=1000 --clear-groups --reset-env -- env PATH=/usr/local/bin:/usr/bin:/bin OUT="$OUT" \
	QT_QPA_PLATFORM=offscreen LANG="${KDC_LANG:-C.UTF-8}" ALLOW_REMOTE="${ALLOW_REMOTE:-0}" PHONES="${PHONES:-}" PLAN="${PLAN:-/rig/plans/fix-trafalgar.json}" PAIR="${PAIR:-}" \
	PLUGIN="${PLUGIN:-on}" PREFERRED="${PREFERRED:-}" WATCH="${WATCH:-60}" ACTIONS="${ACTIONS:-}" LEVEL="${LEVEL:-8}" \
	"${plans[@]}" dbus-run-session -- bash /rig/kdeconnect-person.sh || status=$?
cp /etc/hosts "$OUT/sys/hosts.txt"
pkill -u geoclue geoclue 2>/dev/null
exit "$status"
