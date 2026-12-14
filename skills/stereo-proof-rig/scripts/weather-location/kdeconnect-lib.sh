#!/bin/bash
# SPDX-License-Identifier: MIT
# Sourced as the person (kdeconnect-person.sh without a desktop, kdeconnect-probe.sh in a Plasma login): the stand-in
# phones (kdeconnect-phone.py) and what a person does with them in KDE Connect. P is the results folder.
#   PHONES "NAME:ADDR:PORT:KIND[:FLAGS]" separated by spaces; KIND gnss or network; FLAGS joined by "+": noaccept (the
#          person on the phone does not accept), noshare (the phone does not share its location), acc=METRES (network)
#   PLAN   the phones' plan (nmea-feed.py's form); PLAN_<NAME> for one phone
qdbus=/usr/lib/qt6/bin/qdbus
declare -A PHONE_ID
KDC_PIDS=()
now() { date -u +%FT%T.%3NZ; }
jline() { python3 -I -c 'import json,sys; print(json.dumps(dict(zip(sys.argv[1::2], sys.argv[2::2]))))' "$@"; }
dev() { echo "/modules/kdeconnect/devices/${PHONE_ID[$1]}"; }
devcall() { local name=$1; shift; "$qdbus" org.kde.kdeconnect "$(dev "$name")" "$@" 2>&1; }

# asks the bus whether the name has an owner: a call to org.kde.kdeconnect itself would make D-Bus start a second
# daemon by activation while the first is still starting, and that one's log goes to the bus's output, not ours
kdc_wait_daemon() {
	for _ in $(seq 150); do
		[ "$("$qdbus" org.freedesktop.DBus / org.freedesktop.DBus.NameHasOwner org.kde.kdeconnect 2>/dev/null)" = true ] && return 0
		sleep 0.2
	done
	return 1
}

kdc_start_phones() {
	local spec name addr port kind flags args plan_var acc
	for spec in ${PHONES:-}; do
		IFS=: read -r name addr port kind flags <<< "$spec"
		args=(--addr "$addr" --to 10.76.9.2 --port "$port" --name "$name" --state "$P/phone-$name" --log "$P/phone-$name.jsonl"
			--kind "$kind" --control "$P/control-$name")
		plan_var=PLAN_$name
		args+=(--plan "${!plan_var:-$PLAN}")
		case "+${flags:-}+" in *+noaccept+*) ;; *) args+=(--accept) ;; esac
		case "+${flags:-}+" in *+noshare+*) args+=(--no-share) ;; esac
		acc=$(tr '+' '\n' <<< "${flags:-}" | sed -n 's/^acc=//p')
		[ -n "$acc" ] && args+=(--accuracy "$acc")
		touch "$P/control-$name"
		python3 -I /rig/kdeconnect-phone.py "${args[@]}" > "$P/phone-$name.err" 2>&1 &
		KDC_PIDS+=($!)
		for _ in $(seq 50); do [ -s "$P/phone-$name/device-id" ] && break; sleep 0.2; done
		PHONE_ID[$name]=$(cat "$P/phone-$name/device-id")
	done
	# every phone linked (reachable) before anything is asked of it
	for name in "${!PHONE_ID[@]}"; do
		for _ in $(seq 150); do [ "$(devcall "$name" org.kde.kdeconnect.device.isReachable)" = true ] && break; sleep 0.2; done
		jline t "$(now)" event reachable phone "$name" reachable "$(devcall "$name" org.kde.kdeconnect.device.isReachable)" >> "$P/events.jsonl"
	done
}

# PAIR: the phones a person pairs with from the computer (names separated by spaces), or "all"
kdc_pair() {
	local list=${PAIR:-} name
	[ "$list" = all ] && list="${!PHONE_ID[*]}"
	KDC_PAIRED=$list
	for name in $list; do
		# the person on the computer asks to pair (KDE Connect's own Pair button makes the same call)
		kdeconnect-cli -d "${PHONE_ID[$name]}" --pair > "$P/pair-$name.txt" 2>&1
		for _ in $(seq 100); do [ "$(devcall "$name" org.kde.kdeconnect.device.isPaired)" = true ] && break; sleep 0.2; done
		jline t "$(now)" event "pairing asked" phone "$name" paired "$(devcall "$name" org.kde.kdeconnect.device.isPaired)" >> "$P/events.jsonl"
	done
}

# PLUGIN=on: the person turns the geolocation plugin on for each paired phone (it is off by default)
# ALLOW_REMOTE=1: the person ticks "Allow other computers on the network to access geolocation" on the plugin's page
# for each paired phone; the page writes the plugin's settings file (KdeConnectPluginConfig, QSettings INI), written
# here the same way before the plugin loads
kdc_plugin() {
	local name dir
	if [ "${ALLOW_REMOTE:-0}" = 1 ]; then
		for name in ${KDC_PAIRED:-}; do
			dir=$HOME/.config/kdeconnect/${PHONE_ID[$name]}/kdeconnect_geolocation
			mkdir -p "$dir" && printf '[General]\nallowRemote=true\n' > "$dir/config"
		done
	fi
	if [ "${PLUGIN:-on}" = on ]; then
		for name in ${KDC_PAIRED:-}; do devcall "$name" org.kde.kdeconnect.device.setPluginEnabled kdeconnect_geolocation true > /dev/null; done
		sleep 2
	fi
	for name in "${!PHONE_ID[@]}"; do
		jline t "$(now)" event plugins phone "$name" geolocation-loaded "$(devcall "$name" org.kde.kdeconnect.device.loadedPlugins | grep -c geolocation)" >> "$P/events.jsonl"
	done
	if [ -n "${PREFERRED:-}" ]; then
		"$qdbus" org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.setPreferredGpsProvider "${PHONE_ID[$PREFERRED]}" >> "$P/events.jsonl" 2>&1
	fi
	kdeconnect-cli -l > "$P/devices.txt" 2>&1
	"$qdbus" org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.gpsProviders > "$P/gps-providers.txt" 2>&1
}

# every change of what KDE Connect says about the sharing (Daemon::gpsStatus), with its time
kdc_status_logger() {
	(
		local last="" s
		while :; do
			s=$("$qdbus" org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.gpsStatus 2>&1)
			if [ "$s" != "$last" ]; then jline t "$(now)" status "$s" >> "$P/status.jsonl"; last=$s; fi
			sleep 0.5
		done
	) &
	KDC_PIDS+=($!)
}

# ACTIONS "SECONDS:TARGET:COMMAND" separated by spaces, SECONDS from now; TARGET a phone's name (the command goes to its
# control file: share-off, share-on, disconnect, announce, unpair, quit) or "desktop" (plugin-off=NAME, plugin-on=NAME,
# preferred=NAME, unpair=NAME)
kdc_actions() {
	local t0 a at target cmd verb who
	t0=$(date +%s.%N)
	for a in ${ACTIONS:-}; do
		IFS=: read -r at target cmd <<< "$a"
		(
			sleep "$(python3 -I -c "import sys,time; print(max(0.0, $t0 + float(sys.argv[1]) - time.time()))" "$at")"
			if [ "$target" = desktop ]; then
				IFS== read -r verb who <<< "$cmd"
				case "$verb" in
				plugin-off) devcall "$who" org.kde.kdeconnect.device.setPluginEnabled kdeconnect_geolocation false ;;
				plugin-on) devcall "$who" org.kde.kdeconnect.device.setPluginEnabled kdeconnect_geolocation true ;;
				preferred) "$qdbus" org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.setPreferredGpsProvider "${PHONE_ID[$who]}" ;;
				unpair) devcall "$who" org.kde.kdeconnect.device.unpair ;;
				esac > /dev/null 2>&1
			else
				echo "$cmd" >> "$P/control-$target"
			fi
			jline t "$(now)" at "$at" target "$target" command "$cmd" >> "$P/actions.jsonl"
		) &
		KDC_PIDS+=($!)
	done
}

kdc_snapshot() {
	ss -ltn > "$P/ports-$1.txt" 2>&1
	timeout 5 avahi-browse -r -t -p _nmea-0183._tcp > "$P/avahi-$1.txt" 2>&1
}

kdc_stop() {
	local name
	for name in "${!PHONE_ID[@]}"; do echo quit >> "$P/control-$name"; done
	sleep 1
	kill "${KDC_PIDS[@]}" 2>/dev/null
}
