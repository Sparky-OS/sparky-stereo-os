#!/bin/bash
# stop-pair.sh RUNDIR: power both rig computers off (systemctl poweroff over ssh), then end any QEMU still running after 60 s
# by the pid in RUNDIR (never by a pattern). Needs RIG_KEY.
set -uo pipefail
R=${1:?run folder}; PA=${PORT_A:-2291}; PB=${PORT_B:-2292}
O=(-i "${RIG_KEY:?}" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -o LogLevel=ERROR -o BatchMode=yes)
for p in "$PA" "$PB"; do ssh "${O[@]}" -p "$p" root@127.0.0.1 'systemctl poweroff' 2>/dev/null; done
for p in "$PA" "$PB"; do
	f=$R/pid-$p; [ -f "$f" ] || continue
	pid=$(cat "$f")
	for _ in $(seq 1 30); do kill -0 "$pid" 2>/dev/null || break; sleep 2; done
	kill -0 "$pid" 2>/dev/null && kill "$pid"
done
true
