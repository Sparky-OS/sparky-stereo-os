#!/bin/bash
# case-idle.sh RUNDIR ROOT_IMG AIR_DIR [MINUTES]: two computers near each other, both visible, nobody acting for MINUTES
# (default 10): every notification each one shows is collected (ten-minutes), with KDE Connect's log, the pairing state and
# the HCI trace. Expected after row 990: no pairing request on either; KDE Connect lists the other in its Bluetooth list.
set -uo pipefail
R=${1:?run folder}; IMG=${2:?root image}; AIR=${3:?air folder}; MIN=${4:-10}; HERE=$(cd "$(dirname "$0")" && pwd)
"$HERE/start-pair.sh" "$R" "$IMG" "$AIR" || exit 1
"$HERE/kdeconnect-up.sh" "$R" || exit 1
"$HERE/visible.sh" >/dev/null
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/visible-at"
sleep $(( MIN * 60 ))
for p in "${PORT_A:-2291}" "${PORT_B:-2292}"; do
	"$HERE/vm.sh" "$p" rig 'kdeconnect-cli --list-bluetooth 2>&1' >"$R/list-bluetooth-$p.txt"
done
"$HERE/collect.sh" "$R" ten-minutes
# The switch: B's person turns Bluetooth off in KDE Connect (the D-Bus call the app makes, here with the display name, as the
# published session's call did): the daemon must answer, say "disabled", stop advertising its service, and A must stop
# listing B after its next discovery round (switch-off-*).
"$HERE/vm.sh" "${PORT_B:-2292}" rig 'qdbus6 org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.setLinkProviderState Bluetooth false; echo "exit $?"; qdbus6 org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.linkProviders' >"$R/switch-off-call.txt" 2>&1
sleep 5
"$HERE/vm.sh" "${PORT_B:-2292}" root 'bluetoothctl show | grep -c 185f3df4; systemctl --user -M rig@ show -p NRestarts -p ActiveState rig-kdeconnectd' >"$R/switch-off-adapter-b.txt" 2>&1
sleep 70
"$HERE/vm.sh" "${PORT_A:-2291}" rig 'kdeconnect-cli --list-bluetooth 2>&1' >"$R/switch-off-list-a.txt"
for s in a b; do
	echo "$s: requests $(grep -c '"notify"' "$R/ten-minutes-$s/notify.log"), paired: $(grep -c 'Paired: yes' "$R/ten-minutes-$s/devices.txt")"
done
