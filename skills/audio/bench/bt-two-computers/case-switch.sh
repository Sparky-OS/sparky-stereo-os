#!/bin/bash
# case-switch.sh RUNDIR ROOT_IMG AIR_DIR: KDE Connect's Bluetooth switch on B, in a rig computer with bluetoothd (row 990).
# Three calls of org.kde.kdeconnect.daemon.setLinkProviderState, the D-Bus call the app's switch makes: the internal name
# off ("AsyncLinkProvider" false), the same on again, then the display name off ("Bluetooth" false, what the published
# session sent). After each: the call's reply and exit, linkProviders, whether B's adapter still advertises KDE Connect's
# UUID (bluetoothctl show), and the daemon's state and restarts (switch-N.txt). "Does what it says" means: the reply
# succeeds, linkProviders says so, the UUID is gone when off and back when on, and the daemon never restarts.
set -uo pipefail
R=${1:?run folder}; IMG=${2:?root image}; AIR=${3:?air folder}; HERE=$(cd "$(dirname "$0")" && pwd)
PB=${PORT_B:-2292}
"$HERE/start-pair.sh" "$R" "$IMG" "$AIR" || exit 1
"$HERE/kdeconnect-up.sh" "$R" || exit 1
n=0
for call in "AsyncLinkProvider false" "AsyncLinkProvider true" "Bluetooth false"; do
	n=$((n + 1))
	{
		echo "== setLinkProviderState $call"
		"$HERE/vm.sh" "$PB" rig "qdbus6 org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.setLinkProviderState $call; echo \"exit \$?\"" 2>&1
		sleep 8
		echo "== linkProviders"
		"$HERE/vm.sh" "$PB" rig 'qdbus6 org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.linkProviders 2>&1'
		echo "== B advertises KDE Connect's UUID (lines)"
		"$HERE/vm.sh" "$PB" root 'bluetoothctl show | grep -c 185f3df4'
		echo "== daemon"
		"$HERE/vm.sh" "$PB" root 'systemctl --user -M rig@ show -p ActiveState -p NRestarts rig-kdeconnectd'
	} >"$R/switch-$n.txt" 2>&1
done
"$HERE/collect.sh" "$R" switched
echo "done"
