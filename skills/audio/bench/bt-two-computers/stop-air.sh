#!/bin/bash
# stop-air.sh AIR_DIR: end the relay (by its pid) and remove the btvirt container (by name, its id already recorded).
set -uo pipefail
A=${1:?air folder}; P=${PREFIX:-kc990}
[ -f "$A/relay.pid" ] && kill "$(cat "$A/relay.pid")" 2>/dev/null
rm -f "$A/relay.pid"
docker rm -f "$P-air" >/dev/null 2>&1
true
