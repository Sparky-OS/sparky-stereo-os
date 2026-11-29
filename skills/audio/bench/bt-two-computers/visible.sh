#!/bin/bash
# visible.sh: make both rig computers visible to other devices with no time limit, as a person does with the switch on
# bluedevil's Bluetooth page (BlueZ's Discoverable with DiscoverableTimeout 0); only a visible computer is found by inquiry.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
for p in "${PORT_A:-2291}" "${PORT_B:-2292}"; do
	"$HERE/vm.sh" "$p" root 'bluetoothctl discoverable-timeout 0 >/dev/null; bluetoothctl discoverable on >/dev/null; bluetoothctl show | grep -E "Discoverable:"'
done
