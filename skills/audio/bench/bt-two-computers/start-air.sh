#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# start-air.sh AIR_DIR: the "air" both rig computers share: btvirt's server sockets in AIR_DIR (container PREFIX-air from an
# image with Debian's bluez-test-tools, no network, as your user), and h4-relay.py on AIR_DIR/a.sock, b.sock and c.sock
# (RELAY_NAMES), which the QEMU serial ports connect to (c is case-headset.sh's headset stand-in) (its pid in AIR_DIR/relay.pid; its log AIR_DIR/relay.log).
# btvirt's BR/EDR server (bt-server-bredr) is used: its dual-mode devices need the kernel's ecb(aes) through AF_ALG,
# which this host refuses to user space (README, "Traps"). stop-air.sh AIR_DIR ends both.
# Environment: DOCKER_HOST, CONTAINER_IDS, AIR_IMAGE (default PREFIX-air:1), PREFIX.
set -euo pipefail
A=$(mkdir -p "${1:?air folder}" && cd "$1" && pwd); HERE=$(cd "$(dirname "$0")" && pwd)
P=${PREFIX:-kc990}; : "${CONTAINER_IDS:?}"
for s in "$A"/bt-server-* "$A"/a.sock "$A"/b.sock; do [ -S "$s" ] && unlink "$s"; done
docker run -d --name "$P-air" --ulimit core=1 --network none --user "$(id -u):$(id -g)" --cpus 1 \
	--mount "type=bind,src=$A,dst=/air" "${AIR_IMAGE:-$P-air:1}" btvirt -s/air >/dev/null
docker inspect -f '{{.Id}}' "$P-air" >>"$CONTAINER_IDS"
for _ in $(seq 1 20); do [ -S "$A/bt-server-bredr" ] && break; sleep 0.5; done
# shellcheck disable=SC2086
nohup python3 -I "$HERE/h4-relay.py" "$A" "$A/bt-server-bredr" ${RELAY_NAMES:-a b c} >"$A/relay.log" 2>&1 &
echo $! >"$A/relay.pid"
for _ in $(seq 1 20); do [ -S "$A/a.sock" ] && [ -S "$A/b.sock" ] && break; sleep 0.5; done
[ -S "$A/a.sock" ] && [ -S "$A/b.sock" ] || { echo "relay did not start: $A/relay.log" >&2; exit 1; }
echo "air ready in $A (relay pid $(cat "$A/relay.pid"))"
