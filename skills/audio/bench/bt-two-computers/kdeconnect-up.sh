#!/bin/bash
# kdeconnect-up.sh RUNDIR: make sure KDE Connect's Bluetooth service runs on both computers, the state measured on the real
# machines (each adapter lists UUID 185f3df4-3268-4e3f-9fca-d4d5059915bd in bluetoothctl show). KDE Connect 26.04.3's
# AsyncLinkProvider can lose its start request when its worker thread starts late (the daemon starts the provider before the
# thread has connected to it), and then nothing listens or discovers; restart kdeconnectd (at most three times) and record
# each restart in RUNDIR/kdeconnect-restarts.txt, so a row says whether the published daemon needed it.
# STAGGER=SECONDS: then restart A's kdeconnectd that many seconds later. Both daemons start together, so their 30-second
# discovery rounds fall in the same second, and the published build's two unasked connections cross: each side's pairing
# request is closed by the other's attempt and no pairing completes (seen twice in the rig; two real computers are not in
# step). 15 puts the rounds half a period apart.
set -uo pipefail
R=${1:?run folder}; HERE=$(cd "$(dirname "$0")" && pwd)
up() {
	local p=$1 try up _
	for try in 0 1 2 3; do
		up=0
		# up to KDECONNECT_UP_LIMIT seconds (default 120) for the service before a restart: on a loaded host the daemon's
		# start takes longer than the 30 s once allowed, and a restart then only starts the wait again
		local t0=$(date +%s)
		while [ $(( $(date +%s) - t0 )) -lt "${KDECONNECT_UP_LIMIT:-120}" ]; do
			"$HERE/vm.sh" "$p" root 'bluetoothctl show | grep -q 185f3df4' && { up=1; break; }
			sleep 3
		done
		[ "$up" = 1 ] && { echo "port $p: KDE Connect's Bluetooth service registered (restarts: $try)" >>"$R/kdeconnect-restarts.txt"; break; }
		[ "$try" = 3 ] && { echo "port $p: not registered after 3 restarts" >>"$R/kdeconnect-restarts.txt"; exit 1; }
		"$HERE/vm.sh" "$p" root 'systemctl --user -M rig@ restart rig-kdeconnectd'
	done
}
up "${PORT_A:-2291}"
up "${PORT_B:-2292}"
if [ -n "${STAGGER:-}" ]; then
	sleep "$STAGGER"
	"$HERE/vm.sh" "${PORT_A:-2291}" root 'systemctl --user -M rig@ restart rig-kdeconnectd'
	echo "port ${PORT_A:-2291}: restarted ${STAGGER} s after the other, to put the two discovery rounds out of step" >>"$R/kdeconnect-restarts.txt"
	up "${PORT_A:-2291}"
fi
cat "$R/kdeconnect-restarts.txt"
