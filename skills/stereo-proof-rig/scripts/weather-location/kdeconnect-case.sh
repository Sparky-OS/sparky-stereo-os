#!/bin/bash
# SPDX-License-Identifier: MIT
# kdeconnect-case.sh IMAGE OUTDIR [VAR=VALUE ...]: one KDE Connect geolocation row (kdeconnect-row.sh) in a container of
# its own, no desktop, no graphics card, no network (--network none: KDE Connect's discovery and pairing stay inside the
# container's own namespace, with no address of the machine on it; a veth pair inside gives GeoClue a default route).
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not (stereo-proof-rig, the crash trap).
# Env: ROWS_UTC (a file the row's UTC start and end are appended to), CONTAINER_IDS (a file the container's id is
# appended to before it is removed), CASE_TIMEOUT (seconds, default 300), NAME_PREFIX, RUN_MOUNTS.
# FAR=1 (passed on to the row too): a second container, "another computer", with its own network namespace (also
# --network none) and the row's PID namespace, gets the far end of the row's veth pair and tries to read port 10110 from
# an address that is not one of the computer's own (far-consumer.py, FAR_SECONDS, default 90); its log is OUT/far.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
IMG=$1; OUT=$(mkdir -p "$2" && cd "$2" && pwd); shift 2
envs=(); for kv in "$@"; do envs+=(-e "$kv"); done
mounts=(); for m in ${RUN_MOUNTS:-}; do IFS=: read -r a b c <<< "$m"; mounts+=(--mount "type=bind,src=$a,dst=$b${c:+,readonly}"); done
name=${NAME_PREFIX:-weather-rig}-kdc-$$
start=$(date -u +%FT%TZ)
status=0
far=()
case " $* " in *" FAR=1 "*) far=(1) ;; esac
docker run --name "$name" --pull=never --ulimit core=1 --network none --cap-add NET_ADMIN --cpus 2 \
	--mount "type=bind,src=$HERE,dst=/rig,readonly" --mount "type=bind,src=$OUT,dst=/case" \
	"${mounts[@]}" "${envs[@]}" "$IMG" timeout "${CASE_TIMEOUT:-300}" bash /rig/kdeconnect-row.sh > "$OUT/container.log" 2>&1 &
row=$!
if [ "${#far[@]}" = 1 ]; then
	mkdir -p "$OUT/far"
	for _ in $(seq 300); do [ -e "$OUT/sys/veth-ready" ] && break; sleep 0.2; done
	# its own network namespace (no address of the machine on it), the row's PID namespace (so the row can move the
	# veth end to it by PID), no other capability than NET_ADMIN, the same core limit
	docker run --name "$name-far" --pull=never --ulimit core=1 --network none --pid "container:$name" --cap-add NET_ADMIN --cpus 1 \
		--mount "type=bind,src=$HERE,dst=/rig,readonly" --mount "type=bind,src=$OUT/far,dst=/far" \
		"$IMG" timeout "${CASE_TIMEOUT:-300}" python3 -I /rig/far-consumer.py --addr 10.76.9.50 --to 10.76.9.2 --port 10110 \
		--seconds "${FAR_SECONDS:-90}" --log /far/far.jsonl --ready-dir /far > "$OUT/far/container.log" 2>&1 &
	farpid=$!
fi
wait "$row" || status=$?
if [ "${#far[@]}" = 1 ]; then
	docker stop -t 2 "$name-far" > /dev/null 2>&1 || true
	wait "$farpid" 2>/dev/null || true
	if [ -n "${CONTAINER_IDS:-}" ]; then docker inspect -f '{{.Id}}' "$name-far" >> "$CONTAINER_IDS" 2>/dev/null || true; fi
	docker rm "$name-far" > /dev/null 2>&1 || true
fi
end=$(date -u +%FT%TZ)
if [ -n "${CONTAINER_IDS:-}" ]; then docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS" 2>/dev/null || true; fi
docker rm "$name" > /dev/null 2>&1 || true
if [ -n "${ROWS_UTC:-}" ]; then printf '%s %s %s card=none image=%s status=%s %s\n' "$start" "$end" "$(basename "$OUT")" "$IMG" "$status" "$*" >> "$ROWS_UTC"; fi
exit "$status"
