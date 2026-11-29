#!/bin/bash
# case-headset.sh RUNDIR ROOT_IMG AIR_DIR: a headset stand-in beside the computers: a third guest C on the air's relay
# socket c (start-air.sh AIR_DIR with "a b c") made into a headset: class of device 0x240404 (Audio/Video, headset) from
# BlueZ's main.conf (its chassis "vm" gives no class from the hostname plugin), no KDE Connect, PipeWire with a headset's
# roles (a2dp_sink, hfp_hf). It keeps bluedevil's agent, answered by its stand-in: with no agent its bluetoothd refuses the
# pairing (org.bluez.Error.AuthenticationFailed), so the stand-in confirms the PIN as a headset's button would.
# A's person pairs, trusts and connects it as the Bluetooth page does (collected: headset-connected), the link drops, and
# the headset comes back by itself (an L2CAP ping from C, the way a headset reconnects; collected: headset-back).
# Expected in both builds (row 990 changes nothing for headsets): the headset becomes A's default output each time, and
# BlueZ's fallback connects its sound when it comes back.
set -uo pipefail
R=${1:?run folder}; IMG=$(readlink -f "${2:?root image}"); AIR=$(cd "${3:?air folder}" && pwd); HERE=$(cd "$(dirname "$0")" && pwd)
PA=${PORT_A:-2291}; PC=${PORT_C:-2293}; ADDR_A=00:AA:01:00:00:42
"$HERE/start-pair.sh" "$R" "$IMG" "$AIR" || exit 1
qemu-img create -q -f qcow2 -b "$IMG" -F raw "$R/c.qcow2"
VMDIR=$R RIG_APPEND="rig.name=headset-standin rig.chassis=vm systemd.machine_id=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')" \
	nohup "$HERE/boot-guest.sh" "$R/c.qcow2" "$PC" "$AIR/c.sock" >"$R/qemu-c.log" 2>&1 &
for _ in $(seq 1 90); do "$HERE/vm.sh" "$PC" root true 2>/dev/null && break; sleep 2; done
"$HERE/vm.sh" "$PC" root '
systemctl --user -M rig@ stop rig-kdeconnectd
printf "%s\n" "{\"answers\": [{\"match\": \"PIN\", \"button\": \"PIN correct\", \"after\": 1}, {\"match\": \"PIN\", \"button\": \"Pair\", \"after\": 1}, {\"match\": \"Access request\", \"button\": \"Trust and Authorize\", \"after\": 1}]}" >/home/rig/rig/notify-policy.json
sed -i "s/^#\?Class = .*/Class = 0x240404/" /etc/bluetooth/main.conf
grep -q "^Class = 0x240404" /etc/bluetooth/main.conf || sed -i "s/^\[General\]/[General]\nClass = 0x240404/" /etc/bluetooth/main.conf
printf "monitor.bluez.properties = {\n  bluez5.roles = [ a2dp_sink hfp_hf ]\n}\n" >/etc/wireplumber/wireplumber.conf.d/91-rig-headset.conf
systemctl restart bluetooth
sleep 3
systemctl --user -M rig@ restart wireplumber
sleep 3
bluetoothctl pairable on >/dev/null; bluetoothctl discoverable-timeout 0 >/dev/null; bluetoothctl discoverable on >/dev/null
bluetoothctl show | grep -E "Name|Class|Discoverable:|Pairable:"' >"$R/headset-setup.txt" 2>&1
ADDR_C=$("$HERE/vm.sh" "$PC" root 'bluetoothctl show' | sed -n 's/^Controller \([0-9A-F:]*\).*/\1/p')
"$HERE/vm.sh" "$PA" rig 'printf "%s\n" "{\"answers\": [{\"match\": \"PIN\", \"button\": \"PIN correct\", \"after\": 1}, {\"match\": \"PIN\", \"button\": \"Pair\", \"after\": 1}]}" >~/rig/notify-policy.json'
echo "$ADDR_C" >"$R/headset-address"
# SPEAKERS=1: A has an output of its own chosen by its person (speakers.sh), so the rows show who takes the default
[ -n "${SPEAKERS:-}" ] && "$HERE/speakers.sh" "$PA" >"$R/speakers-a.txt"
"$HERE/vm.sh" "$PA" root "bluetoothctl --timeout 15 scan on >/dev/null 2>&1; bluetoothctl pair $ADDR_C; bluetoothctl trust $ADDR_C; bluetoothctl connect $ADDR_C" >"$R/headset-pair.txt" 2>&1
sleep 20
"$HERE/vm.sh" "$PA" rig 'echo "default: $(pactl get-default-sink)"; pactl list short sinks' >"$R/headset-connected-a.txt" 2>&1
"$HERE/vm.sh" "$PA" root "journalctl -b --no-pager -o short-iso -u bluetooth | grep -E 'Bonded BREDR|Grace period|no fallback'" >>"$R/headset-connected-a.txt" 2>&1
"$HERE/vm.sh" "$PA" root "bluetoothctl disconnect $ADDR_C" >/dev/null 2>&1
sleep 10
"$HERE/vm.sh" "$PA" rig 'echo "default: $(pactl get-default-sink)"; pactl list short sinks' >"$R/headset-gone-a.txt" 2>&1
"$HERE/vm.sh" "$PC" root "l2ping -c 3 $ADDR_A" >"$R/headset-l2ping.txt" 2>&1
sleep 25
"$HERE/vm.sh" "$PA" rig 'echo "default: $(pactl get-default-sink)"; pactl list short sinks; pactl list cards | grep -E "Name: bluez|Active Profile"' >"$R/headset-back-a.txt" 2>&1
"$HERE/vm.sh" "$PA" root "journalctl -b --no-pager -o short-iso -u bluetooth | grep -E 'Bonded BREDR|Grace period|no fallback'" >>"$R/headset-back-a.txt" 2>&1
"$HERE/vm.sh" "$PC" root 'systemctl poweroff' 2>/dev/null
echo done
