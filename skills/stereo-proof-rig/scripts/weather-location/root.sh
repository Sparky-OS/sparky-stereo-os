#!/bin/bash
# SPDX-License-Identifier: MIT
# Inside a rig container, as root: the system bus, GeoClue with a stand-in place, the BBC stand-in, then one real
# startplasma-wayland login as the person (the skill's login-splash/login.sh) with this lane's probe.
# Env: GEO=static|nosource|absent|refused|noagent (GeoClue answers London / runs with no source / is not installed /
#      disallows Plasma by configuration / holds every client because no agent may register), BBC=ok|empty|fail|locatorfail|real|none (the stand-in's mode; real = the
#      network, no stand-in), ROUTE=1 (a default route through a veth pair so Qt says the network is up),
#      LOGIN_LANG, PROBE (the probe script), CASE (/case).
set -uo pipefail
ulimit -c 0
OUT=/case
mkdir -p "$OUT/sys"
mkdir -p /run/dbus
dbus-daemon --system --fork --nopidfile --print-address > "$OUT/sys/system-bus.txt" 2>&1
case "${GEO:-static}" in
absent)
	rm -f /usr/share/dbus-1/system-services/org.freedesktop.GeoClue2.service ;;
*)
	# the stand-in place: London (a capital city), never the station's position; geoclue(5) "geolocation" format
	printf '51.5074\n-0.1278\n20\n1000\n' > /etc/geolocation
	chmod 0644 /etc/geolocation
	conf=/etc/geoclue/conf.d/90-wx769-rig.conf
	{
		printf '[ip]\nenable=false\n[network-nmea]\nenable=false\n[3g]\nenable=false\n[cdma]\nenable=false\n'
		printf '[modem-gps]\nenable=false\n[wifi]\nenable=false\n[compass]\nenable=false\n'
		if [ "${GEO:-static}" = nosource ]; then printf '[static-source]\nenable=false\n'; else printf '[static-source]\nenable=true\n'; fi
		# noagent: an agent list nobody in the session can join, so GeoClue holds every client waiting for an agent
		if [ "${GEO:-static}" = noagent ]; then printf '[agent]\nwhitelist=wx769-no-such-agent\n'; fi
		# refused: the administrator's configuration disallows Plasma (geoclue.conf's per-program entry)
		if [ "${GEO:-static}" = refused ]; then printf '[org.kde.plasmashell]\nallowed=false\nsystem=false\nusers=\n'; fi
	} > "$conf"
	cp "$conf" "$OUT/sys/geoclue-rig.conf"
	runuser -u geoclue -- env G_MESSAGES_DEBUG=all /usr/libexec/geoclue > "$OUT/sys/geoclue.log" 2>&1 &
	for i in $(seq 50); do
		gdbus call --system --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.NameHasOwner org.freedesktop.GeoClue2 2>/dev/null | grep -q true && break
		sleep 0.1
	done ;;
esac
if [ "${ROUTE:-1}" = 1 ]; then
	ip link add wx769a type veth peer name wx769b && ip addr add 10.76.9.2/24 dev wx769a && ip link set wx769a up && ip link set wx769b up \
		&& ip route add default via 10.76.9.1 dev wx769a
	ip route > "$OUT/sys/routes.txt" 2>&1
fi
BBC=${BBC:-ok}
if [ "$BBC" != real ] && [ "$BBC" != none ]; then
	d=$(mktemp -d)
	openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=wx769 rig test authority" -keyout "$d/ca.key" -out "$d/ca.crt" > /dev/null 2>&1
	openssl req -newkey rsa:2048 -nodes -subj "/CN=open.live.bbc.co.uk" -keyout "$d/leaf.key" -out "$d/leaf.csr" > /dev/null 2>&1
	printf 'subjectAltName=DNS:open.live.bbc.co.uk,DNS:weather-broker-cdn.api.bbci.co.uk\n' > "$d/ext"
	openssl x509 -req -in "$d/leaf.csr" -CA "$d/ca.crt" -CAkey "$d/ca.key" -CAcreateserial -days 2 -extfile "$d/ext" -out "$d/leaf.crt" > /dev/null 2>&1
	cp "$d/ca.crt" /usr/local/share/ca-certificates/wx769-rig.crt
	update-ca-certificates > /dev/null 2>&1
	printf '127.0.0.1 open.live.bbc.co.uk weather-broker-cdn.api.bbci.co.uk\n' >> /etc/hosts
	python3 -I /rig/bbc-standin.py /rec "$d/leaf.crt" "$d/leaf.key" "$OUT/sys/bbc-requests.jsonl" "$d/ready" "$BBC" > "$OUT/sys/bbc-standin.log" 2>&1 &
	for i in $(seq 50); do [ -e "$d/ready" ] && break; sleep 0.1; done
fi
chown -R 1000:1000 "$OUT"
# the person's session: the skill's real login, the probe as its DESKTOP_PROBE
export CASE=/case/login DESKTOP_PROBE="${PROBE:-/rig/probe.sh}" NOSHOT=1 MODES="${MODES:-2d}" SETTLE="${SETTLE:-2}"
export QT_LINUX_ACCESSIBILITY_ALWAYS_ON=1
mkdir -p "$CASE" && chown 1000:1000 "$CASE"
status=0
groups=(--init-groups)
# runuser and setpriv --init-groups drop the render group the container was given: keep it by number
if [ -n "${RENDER_GID:-}" ]; then groups=(--groups "$RENDER_GID"); fi
setpriv --reuid=1000 --regid=1000 "${groups[@]}" --reset-env -- env \
	PATH=/usr/local/bin:/usr/bin:/bin USER=person LOGNAME=person SHELL=/bin/bash \
	CASE="$CASE" DESKTOP_PROBE="$DESKTOP_PROBE" NOSHOT=1 MODES="$MODES" SETTLE="$SETTLE" LOGIN_LANG="${LOGIN_LANG:-C.UTF-8}" \
	LIBGL_ALWAYS_SOFTWARE=1 ${__EGL_VENDOR_LIBRARY_FILENAMES:+__EGL_VENDOR_LIBRARY_FILENAMES=$__EGL_VENDOR_LIBRARY_FILENAMES} \
	AFTER="${AFTER:-6}" PROBE_MORE="${PROBE_MORE:-}" CHOOSE="${CHOOSE:-0}" CHOOSE_DOWN="${CHOOSE_DOWN:-0}" OK_LABEL="${OK_LABEL:-OK}" OPEN_LABEL="${OPEN_LABEL:-Set location…}" \
	QT_LINUX_ACCESSIBILITY_ALWAYS_ON=1 STEP="${STEP:-place}" SEED="${SEED:-}" WAIT="${WAIT:-40}" \
	CONFIG_SEED="${CONFIG_SEED:-}" USER_SETUP="${USER_SETUP:-}" \
	bash /rig-scripts/login-splash/login.sh || status=$?
pkill -u geoclue geoclue 2>/dev/null
cp /etc/hosts "$OUT/sys/hosts.txt"
chown -R 1000:1000 "$OUT"
exit "$status"
