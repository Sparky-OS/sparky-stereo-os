#!/bin/bash
# case-connect-roles.sh RUNDIR ROOT_IMG AIR_DIR: what each computer gets when one computer's person presses Connect for the
# other in Bluetooth settings (row 990, continuation 2). Both computers have an output and an input of their own that nobody
# chose (speakers.sh own: "Speakers" 1009 and "Microphone" 2009, as a fresh machine's analog card).
#   WHO=a (default) or b: whose person presses Connect (Device1.Connect, what bluedevil's Connect calls).
#   HEADSET_ON_B=1: a headset stand-in (class 0x240404, guest C on relay socket c) is paired and connected to B first, as B's
#     person would; it takes B's sound, as a new headset does. The stand-in gets an output of its own (speakers.sh own), as
#     a real headset plays what it receives: without one its PipeWire suspends the incoming stream after a few seconds
#     and B's player then waits on a suspended sink for ever.
#   PROFILE=a2dp-sink: the pressing computer's person connects only sound toward the other (Device1.ConnectProfile with
#     the A2DP Sink UUID 0x110B, what Bluetooth settings does for that one profile), so the other computer only receives;
#     Disconnect is then DisconnectProfile.
#   UNASKED=1: the published build's pairing, the unasked request accepted by both stand-ins (it has no person's way); without
#     it A's person pairs in KDE Connect (kdeconnect-cli --pair-bluetooth) and B's person accepts.
# WirePlumber logs at level I on both, so its own choices are in each collection's session.log. With HEADSET_ON_B the
# stand-in's bluetoothd log and controller trace go to headset-standin/. Collected (collect.sh):
# before, connected, disconnected. While connected: the computer that did not press plays a tone to its default output
# (tone-on-OTHER.txt: the output its player is linked to), and the pressing computer plays a tone to the other computer
# (tone-to-OTHER.txt: on the other computer, what receives it and where it is rendered). connector.txt names who pressed.
# Each tone has TONE_LIMIT seconds (default 30) to finish; a player still waiting then is ended and its file says so.
# TONE_FROM=0 leaves out the pressing computer's tone: the emulated controller has one ACL buffer of 192 bytes, and B relaying
# that tone to a headset at aptX HD starves the headset's signalling until its AVDTP request times out (5 s) and it leaves.
# TONE_ON=0 leaves out the other computer's own tone too: its Suspend at the tone's end waits behind the audio in the same
# buffer, times out, and BlueZ aborts the headset's stream. With both at 0 the state after Disconnect is measured alone.
set -uo pipefail
R=${1:?run folder}; IMG=$(readlink -f "${2:?root image}"); AIR=$(cd "${3:?air folder}" && pwd); HERE=$(cd "$(dirname "$0")" && pwd)
PA=${PORT_A:-2291}; PB=${PORT_B:-2292}; PC=${PORT_C:-2293}; ADDR_A=00:AA:01:00:00:42; ADDR_B=00:AA:01:01:00:42
WHO=${WHO:-a}
if [ "$WHO" = a ]; then PW=$PA; PO=$PB; ADDR_O=$ADDR_B; OTHER=b; else PW=$PB; PO=$PA; ADDR_O=$ADDR_A; OTHER=a; fi
DEV_O=/org/bluez/hci0/dev_${ADDR_O//:/_}
"$HERE/start-pair.sh" "$R" "$IMG" "$AIR" || exit 1
mkdir -p "$R" && echo "$WHO" >"$R/connector.txt"
if [ -n "${UNASKED:-}" ]; then STAGGER=15 "$HERE/kdeconnect-up.sh" "$R" || exit 1; else "$HERE/kdeconnect-up.sh" "$R" || exit 1; fi
"$HERE/speakers.sh" "$PA" own >"$R/own-a.txt" 2>&1
"$HERE/speakers.sh" "$PB" own >"$R/own-b.txt" 2>&1
for p in "$PA" "$PB"; do
	"$HERE/vm.sh" "$p" rig 'id=$(wpctl status | sed -n "s/^ *\([0-9]*\)\. WirePlumber .*/\1/p" | head -1); wpctl set-log-level "$id" I >/dev/null 2>&1
python3 - <<"PY"
import math, struct, wave
with wave.open("/home/rig/rig/tone.wav", "w") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000)
    w.writeframes(b"".join(struct.pack("<hh", int(8000 * math.sin(2 * math.pi * 440 * i / 48000)), int(8000 * math.sin(2 * math.pi * 440 * i / 48000))) for i in range(48000 * 8)))
PY'
done
policy='{"answers": [{"match": "KDE Connect on", "button": "Pair", "after": 2}, {"match": "PIN", "button": "PIN correct", "after": 2}, {"match": "Pairing request from", "button": "Accept", "after": 2}, {"match": "asks to connect sound", "button": "Authorize Only", "after": 2}, {"match": "media playback", "button": "Authorize Only", "after": 2}, {"match": "Access request", "button": "Authorize Only", "after": 2}]}'
for p in "$PA" "$PB"; do
	"$HERE/vm.sh" "$p" rig "cat >~/rig/notify-policy.json <<'JSON'
$policy
JSON"
done
if [ -n "${HEADSET_ON_B:-}" ]; then
	qemu-img create -q -f qcow2 -b "$IMG" -F raw "$R/c.qcow2"
	VMDIR=$R RIG_APPEND="rig.name=headset-standin rig.chassis=vm systemd.machine_id=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')" \
		nohup "$HERE/boot-guest.sh" "$R/c.qcow2" "$PC" "$AIR/c.sock" >"$R/qemu-c.log" 2>&1 &
	"$HERE/wait-guest.sh" "$R" "$PC" >>"$R/boot-wait.txt" || exit 1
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
	"$HERE/speakers.sh" "$PC" own >>"$R/headset-setup.txt" 2>&1
	ADDR_C=$("$HERE/vm.sh" "$PC" root 'bluetoothctl show' | sed -n 's/^Controller \([0-9A-F:]*\).*/\1/p')
	echo "$ADDR_C" >"$R/headset-address"
	"$HERE/vm.sh" "$PB" root "bluetoothctl --timeout 15 scan on >/dev/null 2>&1; bluetoothctl pair $ADDR_C; bluetoothctl trust $ADDR_C; bluetoothctl connect $ADDR_C" >"$R/headset-pair.txt" 2>&1
	sleep 20
	"$HERE/vm.sh" "$PB" rig 'echo "default: $(pactl get-default-sink)"; echo "default input: $(pactl get-default-source)"; pactl list short sinks' >"$R/headset-on-b.txt" 2>&1
fi
"$HERE/visible.sh" >/dev/null
if [ -n "${UNASKED:-}" ]; then
	paired=0
	for _ in $(seq 1 60); do
		"$HERE/vm.sh" "$PB" root "bluetoothctl info $ADDR_A" 2>/dev/null | grep -q "Paired: yes" && { paired=1; break; }
		sleep 5
	done
else
	for _ in $(seq 1 36); do
		"$HERE/vm.sh" "$PA" rig 'kdeconnect-cli --list-bluetooth 2>/dev/null' | grep -q "$ADDR_B" && break
		sleep 5
	done
	"$HERE/vm.sh" "$PA" rig "kdeconnect-cli --pair-bluetooth $ADDR_B" >"$R/person-pair.txt" 2>&1
	paired=0
	for _ in $(seq 1 36); do
		"$HERE/vm.sh" "$PA" rig 'kdeconnect-cli -a --id-only 2>/dev/null' | grep -q . && { paired=1; break; }
		sleep 5
	done
fi
[ "$paired" = 1 ] || { "$HERE/collect.sh" "$R" no-pairing; echo "no pairing"; exit 1; }
sleep 15
"$HERE/collect.sh" "$R" before
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/connect-at"
CALL=(Connect); UNCALL=(Disconnect)
[ "${PROFILE:-}" = a2dp-sink ] && { CALL=(ConnectProfile s 0000110b-0000-1000-8000-00805f9b34fb); UNCALL=(DisconnectProfile s 0000110b-0000-1000-8000-00805f9b34fb); }
"$HERE/vm.sh" "$PW" root "busctl call org.bluez $DEV_O org.bluez.Device1 ${CALL[*]}; echo \"exit \$?\"" >"$R/connect.txt" 2>&1
sleep 25
"$HERE/collect.sh" "$R" connected
# the computer that did not press plays to its default output: which output is its player linked to?
[ "${TONE_ON:-1}" = 0 ] || "$HERE/vm.sh" "$PO" rig 'timeout '"${TONE_LIMIT:-30}"' paplay ~/rig/tone.wav || echo "player ended: exit $? (124: still waiting at the limit)" & sleep 2
idx=$(pactl list short sink-inputs | awk "{print \$2}" | head -1)
echo "default output: $(pactl get-default-sink)"
echo "its player plays to: $(pactl list short sinks | awk -v i="$idx" "\$1 == i {print \$2}")"
pw-link -l | grep -A3 -i "paplay\|pulse" | head -12
wait' >"$R/tone-on-$OTHER.txt" 2>&1
# the pressing computer plays to the other computer: what does the other computer do with it?
tone_job=
[ "${TONE_FROM:-1}" = 0 ] || "$HERE/vm.sh" "$PW" rig 'out=$(pactl list short sinks | awk "/bluez_output/ {print \$2}" | head -1); echo "plays to: $out"; timeout '"${TONE_LIMIT:-30}"' paplay -d "$out" ~/rig/tone.wav || echo "player ended: exit $? (124: still waiting at the limit)" & sleep 6; wait' >"$R/tone-from-$WHO.txt" 2>&1 &
[ "${TONE_FROM:-1}" = 0 ] || tone_job=$!
sleep 4
"$HERE/vm.sh" "$PO" rig 'echo "default output: $(pactl get-default-sink)"; echo "default input: $(pactl get-default-source)"
echo "== nodes from the other computer"; pw-dump 2>/dev/null | python3 -c "
import json, sys
for o in json.load(sys.stdin):
    p = (o.get(\"info\") or {}).get(\"props\") or {}
    if o.get(\"type\", \"\").endswith(\"Node\") and str(p.get(\"node.name\", \"\")).startswith(\"bluez\"):
        print(p.get(\"node.name\"), p.get(\"media.class\"), p.get(\"api.bluez5.profile\"), p.get(\"api.bluez5.codec\"), (o.get(\"info\") or {}).get(\"state\"))
"
echo "== links"; pw-link -l' >"$R/tone-to-$OTHER.txt" 2>&1
[ -z "$tone_job" ] || wait "$tone_job"   # only the tone: the headset stand-in's QEMU is a job of this shell too
"$HERE/vm.sh" "$PW" root "busctl call org.bluez $DEV_O org.bluez.Device1 ${UNCALL[*]}; echo \"exit \$?\"" >"$R/disconnect.txt" 2>&1
sleep 10
"$HERE/collect.sh" "$R" disconnected
if [ -n "${HEADSET_ON_B:-}" ]; then
	# the stand-in's own side: what its controller and bluetoothd saw (a link of the air can reach it)
	mkdir -p "$R/headset-standin"
	"$HERE/vm.sh" "$PC" root 'journalctl -b --no-pager -o short-iso -u bluetooth' >"$R/headset-standin/bluetoothd.log" 2>&1
	"$HERE/vm.sh" "$PC" root 'btmon -r /var/log/rig/hci.snoop 2>/dev/null' >"$R/headset-standin/hci.txt" 2>&1
fi
echo "done"
