#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# run-case.sh IMAGE OUTDIR SCENARIO [VAR=VALUE ...]: one fresh container (no network, no graphics card), one login of
# session.sh; the results in OUTDIR. The container is removed also when a step fails.
# Environment: DOCKER_HOST (the container socket), CONTAINER_IDS (a file the container's ID is added to), PREFIX (the
# prefix),
# RUN_MOUNTS ("SRC:DST[:ro] ...", more bind mounts), CPUS (default 4), LIMIT (seconds, default 420), RENDER_NODE (a
# /dev/dri/renderD* node for KWin alone, which ScreenShot2 needs; the session's programs keep the software renderer).
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
IMG=$1; OUT=$(mkdir -p "$2" && cd "$2" && pwd); SCEN=$3; shift 3
[ -z "$(ls -A "$OUT")" ] || { echo "$OUT is not empty" >&2; exit 1; }
: "${CONTAINER_IDS:?}" "${PREFIX:?}"
envs=(); for kv in "$@"; do envs+=(-e "$kv"); done
dev=(); [ -z "${RENDER_NODE:-}" ] || dev=(--device "$RENDER_NODE" --group-add "$(getent group render | cut -d: -f3)" -e "RENDER_NODE=$RENDER_NODE")
mounts=(); for m in ${RUN_MOUNTS:-}; do IFS=: read -r a b c <<< "$m"; mounts+=(--mount "type=bind,src=$a,dst=$b${c:+,readonly}"); done
mkdir -p "$OUT/home"
name=${PREFIX}case-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$name" --pull=never --ulimit core=1 --network none --cap-add SYS_NICE --cpus "${CPUS:-4}" --user 1000:1000 "${dev[@]}" \
	--mount "type=bind,src=$HERE,dst=/lane,readonly" --mount "type=bind,src=$OUT,dst=/case" \
	--mount "type=bind,src=$OUT/home,dst=/home/person" "${mounts[@]}" \
	-e CASE=/case -e SCENARIO="$SCEN" "${envs[@]}" "$IMG" timeout "${LIMIT:-420}" bash /lane/session.sh > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
date -u +%FT%TZ > "$OUT/started.txt"
status=0; docker start -a "$name" > "$OUT/container.log" 2>&1 || status=$?
date -u +%FT%TZ > "$OUT/ended.txt"
rm -rf "$OUT/home/.cache"
echo "$status" > "$OUT/exit.txt"
echo "case $OUT: exit $status"
exit "$status"
