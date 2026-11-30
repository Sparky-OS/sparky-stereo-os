#!/bin/bash
# case-decline-connect.sh RUNDIR ROOT_IMG AIR_DIR: two things a person does with a pairing between two computers (row 990).
# 1. Declined: A's person pairs with B in KDE Connect and B's person presses "Do Not Pair". A is told; nothing comes again
#    by itself on either side in the next WAIT_DECLINED seconds (default 180). Collected: declined.
# 2. Bluetooth's own Connect: A's person pairs again and B's person accepts (Pair, then KDE Connect's Accept, sound
#    "Authorize Only", and "Authorize Only" for the call profiles' access requests, which Connect also brings);
#    OUTPUTS=own (default): both computers have an output and an input of their own that nobody chose (speakers.sh own),
#    OUTPUTS=chosen: only A has an output, chosen as the person's (speakers.sh). A's person presses Connect for B in Bluetooth
#    settings (Device1.Connect, what bluedevil's Connect calls): the card's active profile with its description (the
#    codec is in it), every Bluetooth sink profile with its availability, and the default output are read back
#    (connect-a.txt; collected: connected). Then Disconnect (Device1.Disconnect; collected: disconnected).
# Needs RIG_KEY; the candidate build (the published one has no way for a person to pair over Bluetooth).
set -uo pipefail
R=${1:?run folder}; IMG=${2:?root image}; AIR=${3:?air folder}; HERE=$(cd "$(dirname "$0")" && pwd)
PA=${PORT_A:-2291}; PB=${PORT_B:-2292}; ADDR_B=00:AA:01:01:00:42; DEV_B=/org/bluez/hci0/dev_${ADDR_B//:/_}
policy() {
	"$HERE/vm.sh" "$1" rig "cat >~/rig/notify-policy.json <<'JSON'
$2
JSON"
}
cards() {
	"$HERE/vm.sh" "$PA" rig 'c=$(pactl list cards); a=$(printf "%s\n" "$c" | sed -n "s/^[[:space:]]*Active Profile: //p" | head -1)
echo "active: $a"
printf "%s\n" "$c" | grep -E "^[[:space:]]+${a}: " || true
echo "profiles:"
printf "%s\n" "$c" | grep -E "^[[:space:]]+(a2dp-sink|headset-head-unit|a2dp-source)[^:]*: " || true
pactl list short sinks
echo "default: $(pactl get-default-sink)"'
}
"$HERE/start-pair.sh" "$R" "$IMG" "$AIR" || exit 1
"$HERE/kdeconnect-up.sh" "$R" || exit 1
echo a >"$R/connector.txt"   # A acts; summary.py shows B, the receiving side, first
if [ "${OUTPUTS:-own}" = chosen ]; then
	"$HERE/speakers.sh" "$PA" >"$R/speakers-a.txt"
else
	"$HERE/speakers.sh" "$PA" own >"$R/own-a.txt" 2>&1
	"$HERE/speakers.sh" "$PB" own >"$R/own-b.txt" 2>&1
fi
policy "$PA" '{"answers": [{"match": "KDE Connect on", "button": "Pair", "after": 2}]}'
policy "$PB" '{"answers": [{"match": "KDE Connect on", "button": "Do Not Pair", "after": 2}]}'
"$HERE/visible.sh" >/dev/null
for _ in $(seq 1 36); do
	"$HERE/vm.sh" "$PA" rig 'kdeconnect-cli --list-bluetooth 2>/dev/null' | grep -q "$ADDR_B" && break
	sleep 5
done
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/declined-at"
"$HERE/vm.sh" "$PA" rig "kdeconnect-cli --pair-bluetooth $ADDR_B" >"$R/person-pair-1.txt" 2>&1
sleep "${WAIT_DECLINED:-180}"
"$HERE/collect.sh" "$R" declined
policy "$PB" '{"answers": [{"match": "KDE Connect on", "button": "Pair", "after": 2}, {"match": "Pairing request from", "button": "Accept", "after": 2}, {"match": "asks to connect sound", "button": "Authorize Only", "after": 2}, {"match": "media playback", "button": "Authorize Only", "after": 2}, {"match": "calls", "button": "Authorize Only", "after": 2}, {"match": "is requesting access", "button": "Authorize Only", "after": 2}]}'
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/person-pairs-at"
"$HERE/vm.sh" "$PA" rig "kdeconnect-cli --pair-bluetooth $ADDR_B" >"$R/person-pair-2.txt" 2>&1
paired=0
for _ in $(seq 1 36); do
	"$HERE/vm.sh" "$PA" rig 'kdeconnect-cli -a --id-only 2>/dev/null' | grep -q . && { paired=1; break; }
	sleep 5
done
[ "$paired" = 1 ] || { "$HERE/collect.sh" "$R" no-pairing; echo "no KDE Connect pairing"; exit 1; }
sleep 10
cards >"$R/before-connect-a.txt" 2>&1
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/connect-at"
"$HERE/vm.sh" "$PA" root "busctl call org.bluez $DEV_B org.bluez.Device1 Connect; echo \"exit \$?\"" >"$R/connect.txt" 2>&1
sleep 25
cards >"$R/connect-a.txt" 2>&1
"$HERE/collect.sh" "$R" connected
"$HERE/vm.sh" "$PA" root "busctl call org.bluez $DEV_B org.bluez.Device1 Disconnect; echo \"exit \$?\"" >"$R/disconnect.txt" 2>&1
sleep 10
cards >"$R/disconnect-a.txt" 2>&1
"$HERE/collect.sh" "$R" disconnected
echo "done"
