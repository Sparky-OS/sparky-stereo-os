#!/bin/bash
# SPDX-License-Identifier: MIT
# Inside the rig container, as root: the system bus with the stand-in NetworkManager (NM=unmetered|metered|offline|none), NOAA's
# host on 127.0.0.1 (NOAA_MODE: noaa-standin.py's modes; XRAY="CLASS AGE"), the BBC's on 127.0.0.2 (PLACE, CONDITION, WHEN), one test
# authority for both, a default route so Qt says the network is up, then the person's login with probe.sh.
set -uo pipefail
OUT=/case
mkdir -p "$OUT/sys" /run/dbus /run/sw857 && chmod 1777 /run/sw857
cat > /etc/dbus-1/system.d/sw857-standins.conf <<'XML'
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig><policy user="root"><allow own="org.freedesktop.NetworkManager"/></policy>
<policy context="default"><allow send_destination="org.freedesktop.NetworkManager"/></policy></busconfig>
XML
dbus-daemon --system --fork --nopidfile
echo "${NM:-unmetered}" > /run/sw857/nm && chmod 666 /run/sw857/nm
# NM=none: no NetworkManager on the bus at all (a computer without it)
[ "${NM:-unmetered}" = none ] || python3 -I /rig/fake-nm.py /run/sw857/nm > "$OUT/sys/fake-nm.log" 2>&1 &
d=$(mktemp -d)
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=sw857 rig test authority" -keyout "$d/ca.key" -out "$d/ca.crt" > /dev/null 2>&1
openssl req -newkey rsa:2048 -nodes -subj "/CN=services.swpc.noaa.gov" -keyout "$d/leaf.key" -out "$d/leaf.csr" > /dev/null 2>&1
printf 'subjectAltName=DNS:services.swpc.noaa.gov,DNS:weather-broker-cdn.api.bbci.co.uk,DNS:open.live.bbc.co.uk\n' > "$d/ext"
openssl x509 -req -in "$d/leaf.csr" -CA "$d/ca.crt" -CAkey "$d/ca.key" -CAcreateserial -days 2 -extfile "$d/ext" -out "$d/leaf.crt" > /dev/null 2>&1
cp "$d/ca.crt" /usr/local/share/ca-certificates/sw857-rig.crt
update-ca-certificates > /dev/null 2>&1
printf '127.0.0.1 services.swpc.noaa.gov\n127.0.0.2 weather-broker-cdn.api.bbci.co.uk open.live.bbc.co.uk\n' >> /etc/hosts
echo "${NOAA_MODE:-fresh}" > /run/sw857/mode && chmod 666 /run/sw857/mode
# XRAY="CLASS AGE": the X-ray class NOAA's stand-in reports, measured AGE minutes ago (the Sun's states)
if [ -n "${XRAY:-}" ]; then echo "$XRAY" > /run/sw857/xray && chmod 666 /run/sw857/xray; fi
python3 -I /rig/noaa-standin.py /pkgtests/fixtures /run/sw857 "$d/leaf.crt" "$d/leaf.key" > "$OUT/sys/noaa-standin.log" 2>&1 &
python3 -I /rig/bbc-synth.py "$d/leaf.crt" "$d/leaf.key" "$OUT/sys/bbc-requests.jsonl" "$d/bbc-ready" "${PLACE:-tromso}" "${CONDITION:-Clear Sky}" "${WHEN:-night}" > "$OUT/sys/bbc-synth.log" 2>&1 &
for i in $(seq 50); do [ -e "$d/bbc-ready" ] && [ -e /run/sw857/standin-ready ] && break; sleep 0.1; done
if ! ip route | grep -q '^default'; then
	ip link add sw857a type veth peer name sw857b && ip addr add 10.76.9.2/24 dev sw857a && ip link set sw857a up && ip link set sw857b up \
		&& ip route add default via 10.76.9.1 dev sw857a
fi
chown -R 1000:1000 "$OUT"
# a row in another language: its locale made here (locales ships the definitions)
if [ -n "${LOGIN_LANG:-}" ] && [ "${LOGIN_LANG}" != C.UTF-8 ]; then
	localedef -i "${LOGIN_LANG%%.*}" -f UTF-8 "$LOGIN_LANG" > "$OUT/sys/localedef.txt" 2>&1
fi
export CASE=/case/login
mkdir -p "$CASE" && chown 1000:1000 "$CASE"
groups=(--init-groups)
if [ -n "${RENDER_GID:-}" ]; then groups=(--groups "$RENDER_GID"); fi
status=0
setpriv --reuid=1000 --regid=1000 "${groups[@]}" --reset-env -- env \
	PATH=/usr/local/bin:/usr/bin:/bin USER=person LOGNAME=person SHELL=/bin/bash \
	CASE="$CASE" DESKTOP_PROBE=/rig/probe.sh NOSHOT=1 MODES="${MODES:-2d}" SETTLE="${SETTLE:-2}" LOGIN_LANG="${LOGIN_LANG:-C.UTF-8}" \
	LIBGL_ALWAYS_SOFTWARE=1 ${__EGL_VENDOR_LIBRARY_FILENAMES:+__EGL_VENDOR_LIBRARY_FILENAMES=$__EGL_VENDOR_LIBRARY_FILENAMES} \
	QT_LINUX_ACCESSIBILITY_ALWAYS_ON=1 PLACE="${PLACE:-tromso}" LOOK="${LOOK:-RealWeather}" SW_ENABLED="${SW_ENABLED:-}" \
	SW_SUN="${SW_SUN:-}" PANEL_ICON="${PANEL_ICON:-}" SHADE="${SHADE:-}" \
	SW_LEVEL="${SW_LEVEL:-}" SW_METERED="${SW_METERED:-}" SW_REFRESH="${SW_REFRESH:-}" FETCH="${FETCH:-1}" STALL="${STALL:-}" \
	AFTER="${AFTER:-8}" UNMETER_AT="${UNMETER_AT:-}" METER_AFTER="${METER_AFTER:-}" PAGE="${PAGE:-0}" PAGE_WAIT="${PAGE_WAIT:-8}" \
	HOVER="${HOVER:-0}" HOVER_AT="${HOVER_AT:-}" HOVER_MS="${HOVER_MS:-}" PAGE_ACTION="${PAGE_ACTION:-}" \
	PAGE_ACTION_WAIT="${PAGE_ACTION_WAIT:-10}" SYSTEMD="${SYSTEMD:-standin}" SD_LOGIN_START="${SD_LOGIN_START:-60}" \
	SD_TICK="${SD_TICK:-300}" OBSERVE="${OBSERVE:-0}" \
	bash /rig-scripts/login-splash/login.sh || status=$?
cp /run/sw857/requests.jsonl "$OUT/sys/noaa-requests.jsonl" 2>/dev/null
chown -R 1000:1000 "$OUT"
exit "$status"
