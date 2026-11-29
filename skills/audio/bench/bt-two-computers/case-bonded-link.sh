#!/bin/bash
# case-bonded-link.sh RUNDIR ROOT_IMG AIR_DIR [person]: what happens when a link comes up between two computers that are
# already paired (row 990's third fault): the two are paired first (without "person": the request that appears on its own,
# accepted by the stand-ins as in case-accept.sh; with "person": A's person pairs in KDE Connect with
# kdeconnect-cli --pair-bluetooth, both people confirm the Bluetooth PIN and B's person accepts KDE Connect's request), the
# link is dropped, then kdeconnectd starts again on A as at a new login (after-login, 90 s later); if nothing came back by
# itself, A sends an L2CAP ping to B, which stands for any link to the bonded computer (after-link, 30 s later).
# BONDED_MODE=person is the same as the fourth argument "person".
# Each collection shows what sound device exists on each side, which is the default, the cards' profiles and codecs, and
# bluetoothd's own account of its policy (debug log).
set -uo pipefail
R=${1:?run folder}; IMG=${2:?root image}; AIR=${3:?air folder}; MODE=${4:-${BONDED_MODE:-unasked}}; HERE=$(cd "$(dirname "$0")" && pwd)
PA=${PORT_A:-2291}; PB=${PORT_B:-2292}; ADDR_A=00:AA:01:00:00:42; ADDR_B=00:AA:01:01:00:42
"$HERE/start-pair.sh" "$R" "$IMG" "$AIR" || exit 1
echo a >"$R/connector.txt"   # A starts the link (its daemon at a new login, its L2CAP ping, its person in BONDED_MODE=person); summary.py shows B,
# the receiving side, first
"$HERE/kdeconnect-up.sh" "$R" || exit 1
# SPEAKERS=1: each computer has an output of its own chosen by its person (speakers.sh), so the rows show who takes the
# default when sound between the two connects
if [ -n "${SPEAKERS:-}" ]; then "$HERE/speakers.sh" "$PA" >"$R/speakers-a.txt"; "$HERE/speakers.sh" "$PB" >"$R/speakers-b.txt"; fi
"$HERE/vm.sh" "$PB" rig 'printf "%s\n" "{\"answers\": [{\"match\": \"PIN\", \"button\": \"PIN correct\", \"after\": 2}, {\"match\": \"KDE Connect on\", \"button\": \"Pair\", \"after\": 2}, {\"match\": \"Pairing request from\", \"button\": \"Accept\", \"after\": 2}, {\"match\": \"Access request\", \"button\": \"Trust and Authorize\", \"after\": 2}]}" >~/rig/notify-policy.json'
"$HERE/vm.sh" "$PA" rig 'printf "%s\n" "{\"answers\": [{\"match\": \"PIN\", \"button\": \"PIN correct\", \"after\": 2}, {\"match\": \"KDE Connect on\", \"button\": \"Pair\", \"after\": 2}]}" >~/rig/notify-policy.json'
"$HERE/visible.sh" >/dev/null
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/visible-at"
if [ "$MODE" = person ]; then
	for _ in $(seq 1 30); do "$HERE/vm.sh" "$PA" rig 'kdeconnect-cli --list-bluetooth 2>/dev/null' | grep -q "$ADDR_B" && break; sleep 5; done
	"$HERE/vm.sh" "$PA" rig "kdeconnect-cli --pair-bluetooth $ADDR_B" >"$R/person-pair.txt" 2>&1
	date -u +%Y-%m-%dT%H:%M:%SZ >"$R/person-paired-at"
fi
paired=0
for _ in $(seq 1 60); do
	"$HERE/vm.sh" "$PB" root 'bluetoothctl devices Paired' | grep -q sparkybook && { paired=1; break; }
	sleep 5
done
[ "$paired" = 1 ] || { "$HERE/collect.sh" "$R" no-pairing; echo "no pairing"; exit 0; }
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/paired-at"
sleep 60
"$HERE/collect.sh" "$R" after-pairing
"$HERE/vm.sh" "$PA" root "bluetoothctl disconnect $ADDR_B" >/dev/null 2>&1
sleep 10
"$HERE/vm.sh" "$PA" root 'systemctl --user -M rig@ restart rig-kdeconnectd'
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/login-at"
sleep 90
"$HERE/collect.sh" "$R" after-login
if ! "$HERE/vm.sh" "$PA" root "bluetoothctl info $ADDR_B" | grep -q "Connected: yes"; then
	"$HERE/vm.sh" "$PA" root "l2ping -c 3 $ADDR_B" >"$R/l2ping.txt" 2>&1
	date -u +%Y-%m-%dT%H:%M:%SZ >"$R/link-at"
	sleep 30
	"$HERE/collect.sh" "$R" after-link
fi
echo "done: paired $(cat "$R/paired-at")"
