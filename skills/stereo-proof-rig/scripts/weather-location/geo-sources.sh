#!/bin/bash
# SPDX-License-Identifier: MIT
# Sourced as root inside a rig container (root.sh for a Plasma login, geoclue-row.sh for GeoClue alone): GeoClue on the
# container's system bus with one known source of position, never the machine's own.
#   GEO: one source or several joined by "+":
#     static         /etc/geolocation from STATIC_PLACE ("LAT LON ALT ACCURACY", geoclue(5)); London when unset
#     nmea-socket    [network-nmea] nmea-socket=/run/ww796/nmea.sock, fed by nmea-feed.py with PLAN
#     nmea-avahi     the network NMEA source: avahi-daemon in the container, nmea-feed.py on TCP 10110, published as
#                    _nmea-0183._tcp with avahi-publish-service (TXT from AVAHI_TXT, none when unset)
#     ip             GeoClue's IP source, method ichnaea at its default URL (api.beacondb.net), answered by the stand-in
#     nmea-kdeconnect  the network NMEA source with avahi-daemon in the container and no feeder: KDE Connect's geolocation
#                    plugin serves TCP 10110 and publishes _nmea-0183._tcp itself, fed by a stand-in phone
#                    (kdeconnect-phone.py; row 797)
#     none           every source off
#   The agent whitelist stays as installed: GeoClue 2.8.2 holds every CreateClient until an agent of the client's user
#     has registered (gclue-service-manager.c, on_client_info_new_ready), even with an empty whitelist.
#   STANDINS: a geo-standins.py configuration (under /rig/standins); STANDIN_HOSTS: the host names mapped to 127.0.0.1
#   OUT: the row's folder; the logs go to OUT/sys
geo_standins_start() {
	local out=$OUT/sys
	mkdir -p "$out" /run/ww796 && chmod 1777 /run/ww796
	# Qt's network check and GeoClue's web sources (GNetworkMonitor, full connectivity) need a default route
	if [ "${ROUTE:-1}" = 1 ] && ! ip link show ww796a > /dev/null 2>&1 && ! ip route | grep -q '^default'; then
		ip link add ww796a type veth peer name ww796b && ip addr add 10.76.9.2/24 dev ww796a && ip link set ww796a up \
			&& ip link set ww796b up && ip route add default via 10.76.9.1 dev ww796a
	fi
	ip -brief addr > "$out/addresses.txt" 2>&1
	# every location service a row could reach is answered by the stand-in on this container's loopback
	local hosts=${STANDIN_HOSTS-ipwho.is api.beacondb.net nominatim.openstreetmap.org}
	if [ -n "$hosts" ]; then printf '127.0.0.1 %s\n' "$hosts" >> /etc/hosts; fi
	if [ -n "${STANDINS:-}" ] && [ -n "$hosts" ]; then
		local d san h
		d=$(mktemp -d)
		san=""; for h in $hosts; do san="$san${san:+,}DNS:$h"; done
		openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=ww796 rig test authority" -keyout "$d/ca.key" -out "$d/ca.crt" > /dev/null 2>&1
		openssl req -newkey rsa:2048 -nodes -subj "/CN=geo-standins" -keyout "$d/leaf.key" -out "$d/leaf.csr" > /dev/null 2>&1
		printf 'subjectAltName=%s\n' "$san" > "$d/ext"
		openssl x509 -req -in "$d/leaf.csr" -CA "$d/ca.crt" -CAkey "$d/ca.key" -CAcreateserial -days 2 -extfile "$d/ext" -out "$d/leaf.crt" > /dev/null 2>&1
		cp "$d/ca.crt" /usr/local/share/ca-certificates/ww796-rig.crt
		update-ca-certificates > /dev/null 2>&1
		cp "$STANDINS" "$out/standins.json"
		python3 -I /rig/geo-standins.py "$STANDINS" "$d/leaf.crt" "$d/leaf.key" "$out/standin-requests.jsonl" "$d/ready" > "$out/standins.log" 2>&1 &
		for _ in $(seq 50); do [ -e "$d/ready" ] && break; sleep 0.1; done
	fi
}

geo_sources_start() {
	local out=$OUT/sys
	mkdir -p "$out" /run/ww796 && chmod 1777 /run/ww796
	if [ ! -S /run/dbus/system_bus_socket ]; then
		mkdir -p /run/dbus
		dbus-daemon --system --fork --nopidfile --print-address > "$out/system-bus.txt" 2>&1
	fi
	geo_standins_start
	local conf=/etc/geoclue/conf.d/90-ww796-rig.conf
	{
		printf '[ip]\nenable=false\n[network-nmea]\nenable=false\n[3g]\nenable=false\n[cdma]\nenable=false\n'
		printf '[modem-gps]\nenable=false\n[wifi]\nenable=false\n[compass]\nenable=false\n[static-source]\nenable=false\n'
		local part
		for part in ${GEO//+/ }; do
			case "$part" in
			static) printf '[static-source]\nenable=true\n' ;;
			nmea-socket) printf '[network-nmea]\nenable=true\nnmea-socket=/run/ww796/nmea.sock\n' ;;
			nmea-avahi | nmea-kdeconnect) printf '[network-nmea]\nenable=true\n' ;;
			nmea-tcp | nmea-file) ;;
			ip) printf '[ip]\nenable=true\nmethod=ichnaea\n' ;;
			none) ;;
			*) echo "geo-sources: unknown GEO part '$part'" >&2; return 2 ;;
			esac
		done
	} > "$conf"
	cp "$conf" "$out/geoclue-rig.conf"
	case "+$GEO+" in *+static+*)
		local sp=${STATIC_PLACE:-51.5074 -0.1278 20 1000}
		read -r lat lon alt acc <<< "${sp//_/ }"
		printf '%s\n%s\n%s\n%s\n' "$lat" "$lon" "$alt" "$acc" > /etc/geolocation
		chmod 0644 /etc/geolocation
		cp /etc/geolocation "$out/geolocation.txt" ;;
	esac
	case "+$GEO+" in *+nmea-socket+*)
		python3 -I /rig/nmea-feed.py unix:/run/ww796/nmea.sock "${PLAN:?a feeder plan}" "$out/nmea-sent.jsonl" /run/ww796/feed-ready > "$out/nmea-feed.log" 2>&1 &
		for _ in $(seq 50); do [ -e /run/ww796/feed-ready ] && break; sleep 0.1; done ;;
	esac
	case "+$GEO+" in *+nmea-avahi+*)
		python3 -I /rig/nmea-feed.py tcp:0.0.0.0:10110 "${PLAN:?a feeder plan}" "$out/nmea-sent.jsonl" /run/ww796/feed-ready > "$out/nmea-feed.log" 2>&1 &
		for _ in $(seq 50); do [ -e /run/ww796/feed-ready ] && break; sleep 0.1; done
		# GeoClue connects to the host name the service resolves to; the container's own name is mapped to its address
		printf '10.76.9.2 %s.local\n' "$(hostname)" >> /etc/hosts
		mkdir -p /run/avahi-daemon
		avahi-daemon --daemonize --no-chroot > "$out/avahi-daemon.log" 2>&1
		for _ in $(seq 50); do avahi-browse -a -t -p > /dev/null 2>&1 && break; sleep 0.2; done
		# shellcheck disable=SC2086
		avahi-publish-service "NMEA over TCP" _nmea-0183._tcp 10110 ${AVAHI_TXT:-} > "$out/avahi-publish.log" 2>&1 &
		sleep 2
		avahi-browse -r -t -p _nmea-0183._tcp > "$out/avahi-browse.txt" 2>&1 ;;
	esac
	case "+$GEO+" in *+nmea-kdeconnect+*)
		# the plugin publishes the service through Avahi on this container's system bus; GeoClue connects to the host
		# name the service resolves to, mapped to the container's address (no mDNS name lookup in a container)
		printf '10.76.9.2 %s.local\n' "$(hostname)" >> /etc/hosts
		mkdir -p /run/avahi-daemon
		avahi-daemon --daemonize --no-chroot > "$out/avahi-daemon.log" 2>&1
		for _ in $(seq 50); do avahi-browse -a -t -p > /dev/null 2>&1 && break; sleep 0.2; done
		# the stand-in phones' own addresses: KDE Connect ignores an identity sent from a loopback address
		ip addr add 10.76.9.11/24 dev ww796a && ip addr add 10.76.9.12/24 dev ww796a
		ip -brief addr > "$out/addresses.txt" 2>&1 ;;
	esac
	case "+$GEO+" in *+nmea-tcp+*)
		# for Qt Positioning's own nmea plugin (nmea.source=socket://127.0.0.1:10111); GeoClue does not see it
		python3 -I /rig/nmea-feed.py tcp:127.0.0.1:10111 "${PLAN:?a feeder plan}" "$out/nmea-sent-tcp.jsonl" /run/ww796/tcp-ready > "$out/nmea-feed-tcp.log" 2>&1 &
		for _ in $(seq 50); do [ -e /run/ww796/tcp-ready ] && break; sleep 0.1; done ;;
	esac
	case "+$GEO+" in *+nmea-file+*)
		# the whole plan as a file, for the nmea plugin's file (simulation) mode (nmea.source=file:///run/ww796/plan.nmea)
		python3 -I /rig/nmea-feed.py file:/run/ww796/plan.nmea "${PLAN:?a feeder plan}" "$out/nmea-sent-file.jsonl" && chmod 0644 /run/ww796/plan.nmea
		cp /run/ww796/plan.nmea "$out/plan.nmea" ;;
	esac
	runuser -u geoclue -- env G_MESSAGES_DEBUG=all /usr/libexec/geoclue > "$out/geoclue.log" 2>&1 &
	for _ in $(seq 50); do
		gdbus call --system --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.NameHasOwner org.freedesktop.GeoClue2 2>/dev/null | grep -q true && break
		sleep 0.1
	done
	date -u +%FT%T.%3NZ > "$out/geoclue-started.txt"
}
