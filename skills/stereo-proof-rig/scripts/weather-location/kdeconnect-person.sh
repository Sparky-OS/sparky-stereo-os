#!/bin/bash
# SPDX-License-Identifier: MIT
# As the person, in a session bus of its own (kdeconnect-row.sh): KDE Connect's daemon, GeoClue's demo agent, the
# stand-in phones and what a person does with them (kdeconnect-lib.sh: PHONES, PLAN, PAIR, PLUGIN, PREFERRED, ACTIONS),
# then a GeoClue client (gclue-watch.py) for WATCH seconds (0: none) at LEVEL (8 exact, 4 city) while ACTIONS happen.
# LANG: the session's language (KDE Connect's sentences are read in it).
# Results in OUT/person: kdeconnectd.log, phone-NAME.jsonl, events.jsonl, status.jsonl (every change of KDE Connect's
# gpsStatus with its time), devices.txt, gps-providers.txt, ports-*.txt, avahi-*.txt, watch.jsonl, actions.jsonl.
set -u
P=$OUT/person
mkdir -p "$P"
export HOME=$OUT/home XDG_RUNTIME_DIR=/tmp/kdc-run-$$ QT_QPA_PLATFORM=offscreen
export QT_LOGGING_RULES="kdeconnect.core.debug=true;kdeconnect.plugin.geolocation.debug=true"
mkdir -p "$HOME/.config" "$XDG_RUNTIME_DIR" && chmod 700 "$XDG_RUNTIME_DIR"
. /rig/kdeconnect-lib.sh

/usr/libexec/geoclue-2.0/demos/agent > "$P/agent.log" 2>&1 &
KDC_PIDS+=($!)
kdeconnectd > "$P/kdeconnectd.log" 2>&1 &
KDC_PIDS+=($!)
kdc_wait_daemon
jline t "$(now)" event "daemon up" lang "${LANG:-}" > "$P/events.jsonl"
kdc_start_phones
kdc_pair
kdc_plugin
kdc_status_logger
kdc_snapshot before
kdc_actions
if [ "${WATCH:-60}" != 0 ]; then
	python3 -I /rig/gclue-watch.py "$WATCH" --level "${LEVEL:-8}" > "$P/watch.jsonl" 2> "$P/watch.err"
fi
kdc_snapshot after
sleep 2
"$qdbus" org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.gpsStatus > "$P/status-final.txt" 2>&1
kdc_stop
wait 2>/dev/null
exit 0
