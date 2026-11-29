#!/bin/bash
# kdeconnect-up.sh RUNDIR: make sure KDE Connect's Bluetooth service runs on both computers, the state measured on the real
# machines (each adapter lists UUID 185f3df4-3268-4e3f-9fca-d4d5059915bd in bluetoothctl show). KDE Connect 26.04.3's
# AsyncLinkProvider can lose its start request when its worker thread starts late (the daemon starts the provider before the
# thread has connected to it), and then nothing listens or discovers; restart kdeconnectd (at most three times) and record
# each restart in RUNDIR/kdeconnect-restarts.txt, so a row says whether the published daemon needed it.
set -uo pipefail
R=${1:?run folder}; HERE=$(cd "$(dirname "$0")" && pwd)
for p in "${PORT_A:-2291}" "${PORT_B:-2292}"; do
	for try in 0 1 2 3; do
		up=0
		for _ in $(seq 1 15); do
			"$HERE/vm.sh" "$p" root 'bluetoothctl show | grep -q 185f3df4' && { up=1; break; }
			sleep 2
		done
		[ "$up" = 1 ] && { echo "port $p: KDE Connect's Bluetooth service registered (restarts: $try)" >>"$R/kdeconnect-restarts.txt"; break; }
		[ "$try" = 3 ] && { echo "port $p: not registered after 3 restarts" >>"$R/kdeconnect-restarts.txt"; exit 1; }
		"$HERE/vm.sh" "$p" root 'systemctl --user -M rig@ restart rig-kdeconnectd'
	done
done
cat "$R/kdeconnect-restarts.txt"
