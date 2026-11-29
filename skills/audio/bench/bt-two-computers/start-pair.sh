#!/bin/bash
# start-pair.sh RUNDIR ROOT_IMG AIR_DIR: boot the two computers of the rig from fresh overlays of ROOT_IMG (mkroot-guest.sh),
# both on the "air" in AIR_DIR (start-air.sh: btvirt's BR/EDR server behind h4-relay.py; A joins a.sock, B b.sock):
#   A, "sparkybook", a laptop (the A10's role), ssh on 127.0.0.1:PORT_A (default 2291)
#   B, "station", a desktop, ssh on 127.0.0.1:PORT_B (default 2292)
# and wait until both answer ssh. One RUNDIR per case: the overlays, sockets, serial logs and pid files stay there;
# stop-pair.sh RUNDIR powers both off. Every case starts from new overlays, never from a guest that ran a case before.
set -euo pipefail
R=$(mkdir -p "${1:?run folder}" && cd "$1" && pwd); IMG=$(readlink -f "${2:?root image}"); AIR=$(cd "${3:?air folder}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
PA=${PORT_A:-2291}; PB=${PORT_B:-2292}; KEY=${RIG_KEY:?ssh key of the rig}
qemu-img create -q -f qcow2 -b "$IMG" -F raw "$R/a.qcow2"
qemu-img create -q -f qcow2 -b "$IMG" -F raw "$R/b.qcow2"
mid() { head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n'; }
VMDIR=$R RIG_APPEND="rig.name=sparkybook rig.chassis=laptop systemd.machine_id=$(mid)" \
	nohup "$HERE/boot-guest.sh" "$R/a.qcow2" "$PA" "$AIR/a.sock" >"$R/qemu-a.log" 2>&1 &
sleep 1
VMDIR=$R RIG_APPEND="rig.name=station rig.chassis=desktop systemd.machine_id=$(mid)" \
	nohup "$HERE/boot-guest.sh" "$R/b.qcow2" "$PB" "$AIR/b.sock" >"$R/qemu-b.log" 2>&1 &
O=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -o LogLevel=ERROR -o BatchMode=yes)
for p in "$PA" "$PB"; do
	for _ in $(seq 1 90); do
		ssh "${O[@]}" -p "$p" root@127.0.0.1 true 2>/dev/null && break
		sleep 2
	done
	ssh "${O[@]}" -p "$p" root@127.0.0.1 true || { echo "guest on port $p did not answer" >&2; exit 1; }
done
date -u +%Y-%m-%dT%H:%M:%SZ >"$R/started"
echo "both computers up: A port $PA, B port $PB"
