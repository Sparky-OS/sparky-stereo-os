#!/bin/bash
# case-person.sh RUNDIR ROOT_IMG AIR_DIR: the person's way (row 990).
# 1. A's person pairs with B in KDE Connect (kdeconnect-cli --pair-bluetooth, what the app's Pair button calls). The
#    stand-ins answer as the two people would: both confirm the Bluetooth PIN ("Pair"), B's person accepts KDE Connect's
#    pairing request ("Accept"). Collected: requested (each side's requests, their words and buttons).
# 2. The KDE Connect link over Bluetooth: A pings B (kdeconnect-cli --ping); B's notification shows it. No sound device
#    exists or is default on either side. Collected: linked.
# 3. A's person starts sound to B: Device1.ConnectProfile with A2DP Sink (what Bluetooth's Connect for that profile does);
#    B's person allows it if asked. The card's active profile and codec are read back (pactl, pw-dump), and the default
#    output on each side. Collected: sound.
# 4. A's person ends it (Device1.DisconnectProfile). Collected: ended.
set -uo pipefail
R=${1:?run folder}; IMG=${2:?root image}; AIR=${3:?air folder}; HERE=$(cd "$(dirname "$0")" && pwd)
PA=${PORT_A:-2291}; PB=${PORT_B:-2292}; ADDR_A=00:AA:01:00:00:42; ADDR_B=00:AA:01:01:00:42; A2DP_SINK=0000110b-0000-1000-8000-00805f9b34fb
"$HERE/start-pair.sh" "$R" "$IMG" "$AIR" || exit 1
"$HERE/kdeconnect-up.sh" "$R" || exit 1
"$HERE/vm.sh" "$PB" rig 'printf "%s\n" "{\"answers\": [{\"match\": \"PIN\", \"button\": \"Pair\", \"after\": 2}, {\"match\": \"PIN\", \"button\": \"PIN correct\", \"after\": 2}, {\"match\": \"Pairing request from\", \"button\": \"Accept\", \"after\": 2}, {\"match\": \"asks to connect sound\", \"button\": \"Authorize Only\", \"after\": 2}]}" >~/rig/notify-policy.json'
"$HERE/vm.sh" "$PA" rig 'printf "%s\n" "{\"answers\": [{\"match\": \"PIN\", \"button\": \"Pair\", \"after\": 2}, {\"match\": \"PIN\", \"button\": \"PIN correct\", \"after\": 2}]}" >~/rig/notify-policy.json'
"$HERE/visible.sh" >/dev/null
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/visible-at"
listed=0
for _ in $(seq 1 36); do
	"$HERE/vm.sh" "$PA" rig 'kdeconnect-cli --list-bluetooth 2>/dev/null' | grep -q "$ADDR_B" && { listed=1; break; }
	sleep 5
done
"$HERE/vm.sh" "$PA" rig 'kdeconnect-cli --list-bluetooth 2>&1' >"$R/list-bluetooth-a.txt"
[ "$listed" = 1 ] || { "$HERE/collect.sh" "$R" not-listed; echo "B never listed on A"; exit 1; }
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/person-pairs-at"
"$HERE/vm.sh" "$PA" rig "kdeconnect-cli --pair-bluetooth $ADDR_B" >"$R/person-pair.txt" 2>&1
paired=0
for _ in $(seq 1 36); do
	"$HERE/vm.sh" "$PA" rig 'kdeconnect-cli -a --id-only 2>/dev/null' | grep -q . && { paired=1; break; }
	sleep 5
done
"$HERE/collect.sh" "$R" requested
[ "$paired" = 1 ] || { echo "no KDE Connect pairing"; exit 1; }
"$HERE/vm.sh" "$PA" rig 'kdeconnect-cli -a; for d in $(kdeconnect-cli -a --id-only); do kdeconnect-cli -d "$d" --ping-msg "ping over Bluetooth from sparkybook"; done' >"$R/ping.txt" 2>&1
sleep 15
"$HERE/collect.sh" "$R" linked
"$HERE/vm.sh" "$PA" root "busctl call org.bluez /org/bluez/hci0/dev_${ADDR_B//:/_} org.bluez.Device1 ConnectProfile s $A2DP_SINK" >"$R/sound-start.txt" 2>&1
sleep 20
"$HERE/vm.sh" "$PA" rig 'pactl list cards | grep -E "Name: bluez|Active Profile|api.bluez5.codec|api.bluez5.profile"; echo; pactl list short sinks; echo "default: $(pactl get-default-sink)"' >"$R/sound-a.txt" 2>&1
"$HERE/collect.sh" "$R" sound
"$HERE/vm.sh" "$PA" root "busctl call org.bluez /org/bluez/hci0/dev_${ADDR_B//:/_} org.bluez.Device1 DisconnectProfile s $A2DP_SINK" >"$R/sound-end.txt" 2>&1
sleep 10
"$HERE/collect.sh" "$R" ended
echo "done"
