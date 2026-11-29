#!/bin/bash
# case-accept.sh RUNDIR ROOT_IMG AIR_DIR: the request that appears on its own, accepted as a person who takes it for a test
# would (row 990): on B (station) the stand-in presses "PIN correct" and, for an access request, "Trust and Authorize";
# on A (sparkybook) it presses "PIN correct". Then: what is connected and made default once the two are paired
# (collected as after-accept, 90 s after the pairing), the pairing removed on both sides with nobody answering any more,
# and whether a request comes again in the next WAIT_AFTER_REMOVAL seconds (collected as after-removal).
# If no pairing happens within WAIT_PAIRING seconds (the fixed build: no request appears), that is collected as no-pairing.
# RECONNECT=1: after after-accept, the link is dropped on A and nobody acts for WAIT_RECONNECT seconds (after-reconnect):
# what comes back and what connects then does it by itself.
set -uo pipefail
R=${1:?run folder}; IMG=${2:?root image}; AIR=${3:?air folder}; HERE=$(cd "$(dirname "$0")" && pwd)
PA=${PORT_A:-2291}; PB=${PORT_B:-2292}
"$HERE/start-pair.sh" "$R" "$IMG" "$AIR" || exit 1
echo a >"$R/connector.txt"   # A's daemon starts the request (the published build's unasked request); summary.py shows B, the receiving side, first
"$HERE/kdeconnect-up.sh" "$R" || exit 1
"$HERE/vm.sh" "$PB" rig 'printf "%s\n" "{\"answers\": [{\"match\": \"PIN\", \"button\": \"PIN correct\", \"after\": 2}, {\"match\": \"Access request\", \"button\": \"Trust and Authorize\", \"after\": 2}, {\"match\": \"KDE Connect\", \"button\": \"Pair\", \"after\": 2}]}" >~/rig/notify-policy.json'
"$HERE/vm.sh" "$PA" rig 'printf "%s\n" "{\"answers\": [{\"match\": \"PIN\", \"button\": \"PIN correct\", \"after\": 2}, {\"match\": \"KDE Connect\", \"button\": \"Pair\", \"after\": 2}]}" >~/rig/notify-policy.json'
"$HERE/visible.sh" >/dev/null
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/visible-at"
paired=0
for _ in $(seq 1 $(( ${WAIT_PAIRING:-300} / 5 ))); do
	if "$HERE/vm.sh" "$PB" root 'bluetoothctl devices Paired | grep -q sparkybook'; then paired=1; break; fi
	sleep 5
done
if [ "$paired" = 0 ]; then
	"$HERE/collect.sh" "$R" no-pairing
	echo "no pairing within ${WAIT_PAIRING:-300} s"
	exit 0
fi
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/paired-at"
sleep 90
"$HERE/collect.sh" "$R" after-accept
if [ -n "${RECONNECT:-}" ]; then
	# the link drops (out of range, a suspend) and nobody acts: whatever reconnects and connects now does it by itself
	"$HERE/vm.sh" "$PA" root 'bluetoothctl disconnect 00:AA:01:01:00:42' >/dev/null 2>&1
	date -u +%Y-%m-%dT%H:%M:%SZ >"$R/disconnected-at"
	sleep "${WAIT_RECONNECT:-150}"
	"$HERE/collect.sh" "$R" after-reconnect
fi
for p in "$PA" "$PB"; do "$HERE/vm.sh" "$p" rig 'printf "%s\n" "{\"answers\": []}" >~/rig/notify-policy.json'; done
"$HERE/vm.sh" "$PA" root 'bluetoothctl remove 00:AA:01:01:00:42' >/dev/null 2>&1
"$HERE/vm.sh" "$PB" root 'bluetoothctl remove 00:AA:01:00:00:42' >/dev/null 2>&1
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/removed-at"
sleep "${WAIT_AFTER_REMOVAL:-300}"
"$HERE/collect.sh" "$R" after-removal
echo "paired at $(cat "$R/paired-at"), removed at $(cat "$R/removed-at")"
