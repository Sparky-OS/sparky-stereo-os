#!/bin/bash
# collect.sh RUNDIR LABEL: copy from both computers what a row reads into RUNDIR/LABEL-{a,b}/:
# notify.log (every notification and button press), kdeconnectd.log and session.log (the user journal), bluetoothd.log,
# devices.txt (bluetoothctl's devices, paired and trusted, with each one's info), sinks.txt (pactl's sinks and sources and the
# default output and input), links.txt (pw-link -l: what plays into what), cards.txt (each Bluetooth card's active profile
# with its description, where the codec is named),
# pwcards.txt (the Bluetooth cards and their active profile and codec), hci.txt (btmon -r of the trace), linkproviders.txt.
# Needs RIG_KEY; PORT_A and PORT_B as in start-pair.sh.
set -uo pipefail
R=${1:?run folder}; LABEL=${2:?label}; HERE=$(cd "$(dirname "$0")" && pwd)
PA=${PORT_A:-2291}; PB=${PORT_B:-2292}
for side in a b; do
	p=$PA; [ "$side" = b ] && p=$PB
	out=$R/$LABEL-$side; mkdir -p "$out"
	"$HERE/vm.sh" "$p" rig 'cat ~/rig/notify.log 2>/dev/null' >"$out/notify.log"
	"$HERE/vm.sh" "$p" root 'journalctl -b --no-pager -o short-iso _UID=1001 | grep -E "kdeconnect" ' >"$out/kdeconnectd.log"
	"$HERE/vm.sh" "$p" root 'journalctl -b --no-pager -o short-iso _UID=1001' >"$out/session.log"
	"$HERE/vm.sh" "$p" root 'journalctl -b --no-pager -o short-iso -u bluetooth' >"$out/bluetoothd.log"
	"$HERE/vm.sh" "$p" root 'bluetoothctl show; echo; for d in $(bluetoothctl devices | cut -d" " -f2); do bluetoothctl info "$d"; echo; done' >"$out/devices.txt"
	"$HERE/vm.sh" "$p" rig 'echo "default: $(pactl get-default-sink)"; echo "default input: $(pactl get-default-source)"; pactl list short sinks; echo; pactl list short sources' >"$out/sinks.txt" 2>&1
	"$HERE/vm.sh" "$p" rig 'pw-link -l 2>&1' >"$out/links.txt" 2>&1
	"$HERE/vm.sh" "$p" rig 'c=$(pactl list cards); printf "%s\n" "$c" | awk "/^Card #/{card=\"\"} /Name: bluez_card/{card=\$2} card && /Active Profile:/{print card, \$0}"; for a in $(printf "%s\n" "$c" | sed -n "s/^[[:space:]]*Active Profile: //p"); do printf "%s\n" "$c" | grep -E "^[[:space:]]+${a}: " | head -1; done' >"$out/cards.txt" 2>&1
	"$HERE/vm.sh" "$p" rig 'pw-dump 2>/dev/null | python3 -c "
import json, sys
for o in json.load(sys.stdin):
    p = (o.get(\"info\") or {}).get(\"props\") or {}
    if str(p.get(\"device.api\", \"\")) == \"bluez5\" or str(p.get(\"api.bluez5.address\", \"\")):
        keys = (\"device.name\", \"node.name\", \"media.class\", \"api.bluez5.profile\", \"api.bluez5.codec\", \"device.profile.name\", \"device.form-factor\", \"device.icon-name\")
        print(o.get(\"type\", \"\").split(\":\")[-1], {k: p[k] for k in keys if k in p})
"' >"$out/pwcards.txt" 2>&1
	"$HERE/vm.sh" "$p" rig 'qdbus6 org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.linkProviders 2>&1' >"$out/linkproviders.txt"
	"$HERE/vm.sh" "$p" root 'btmon -r /var/log/rig/hci.snoop 2>/dev/null' >"$out/hci.txt"
done
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/$LABEL.collected"
