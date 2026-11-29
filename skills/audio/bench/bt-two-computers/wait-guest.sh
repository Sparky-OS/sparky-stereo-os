#!/bin/bash
# wait-guest.sh RUNDIR PORT: wait until the rig computer on PORT answers ssh, for at most GUEST_BOOT_LIMIT seconds
# (default 900). On a loaded host a guest's boot took longer than the 180 s the cases used to allow ("Connection refused",
# then "guest on port 2291 did not answer"); the wait now ends on the guest's readiness, or at once when its QEMU process
# (RUNDIR/pid-PORT, written by QEMU) is gone, or at the limit, and says which, with the seconds it took.
set -uo pipefail
R=${1:?run folder}; P=${2:?port}; LIMIT=${GUEST_BOOT_LIMIT:-900}
O=(-i "${RIG_KEY:?ssh key of the rig}" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=10 -o LogLevel=ERROR -o BatchMode=yes)
start=$(date +%s)
seen_pid=0
while :; do
	now=$(date +%s); took=$((now - start))
	if ssh "${O[@]}" -p "$P" root@127.0.0.1 true 2>/dev/null; then
		echo "guest on port $P answered after ${took} s"
		exit 0
	fi
	if [ -f "$R/pid-$P" ]; then
		seen_pid=1
		kill -0 "$(cat "$R/pid-$P")" 2>/dev/null || { echo "guest on port $P: its QEMU process ended after ${took} s (see $R/qemu-*.log)" >&2; exit 1; }
	elif [ "$seen_pid" = 1 ] || [ "$took" -gt 60 ]; then
		echo "guest on port $P: no QEMU process (no $R/pid-$P) after ${took} s (see $R/qemu-*.log)" >&2
		exit 1
	fi
	[ "$took" -ge "$LIMIT" ] && { echo "guest on port $P did not answer within ${LIMIT} s (GUEST_BOOT_LIMIT)" >&2; exit 1; }
	sleep 3
done
