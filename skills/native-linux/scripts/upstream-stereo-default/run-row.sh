#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# SPDX-License-Identifier: MIT
# run-row.sh NAME IMAGE CARD ROUTE OUTPUT PROG [ARGS]: one row in one fresh container (row 819).
# CARD amd | nvidia-zink | nvidia-own; ROUTE wayland | x11; OUTPUT 3d | 2d; PROG the Bino inside the container
# (/opt/bino-b7fb3e2/bin/bino, /opt/bino-head/bin/bino or /usr/bin/bino). Writes ROWS/NAME and one line to ROWS/windows.tsv.
set -euo pipefail
NAME=${1:?}; IMAGE=${2:?}; CARD=${3:?}; ROUTE=${4:?}; OUTPUT=${5:?}; PROG=${6:?}; ARGS=${7:-}
: "${WORK:?work folder: hw/, film/, rows}" "${PREFIX:?}" "${CONTAINER_IDS:?}" "${DOCKER_HOST:?}"
HERE=$(cd "$(dirname "$0")" && pwd); PROOF=${PROOF_SCRIPTS:-$HERE/../../../stereo-proof-rig/scripts}
ROWS=${ROWS:-$WORK/rows}; BUILDS=${BUILDS:?the folder holding the bino-* prefixes}
WAIT=${WAIT:-14}
OUT=$ROWS/$NAME; rm -rf "$OUT"; mkdir -p "$OUT"
case $CARD in
	amd) node=${AMD_NODE:-/dev/dri/renderD128}; dev=(--device "$node" --group-add "$(stat -c %g "$node")") ;;
	nvidia-*) dev=(--device nvidia.com/gpu=0 --group-add "$(stat -c %g "${NVIDIA_NODE:-/dev/dri/renderD129}")") ;;
	*) echo "unknown card $CARD" >&2; exit 2 ;;
esac
C=$PREFIX-row-$$
start=$(date -u --iso-8601=seconds)
docker create --name "$C" --pull=never --ulimit core=1 --platform linux/amd64 --cpus 4 --network none \
	--user 1000:1000 --cap-add SYS_NICE --shm-size 512m "${dev[@]}" \
	--mount "type=bind,src=$HERE,dst=/rig,readonly" \
	--mount "type=bind,src=$(cd "$PROOF" && pwd),dst=/skills,readonly" \
	--mount "type=bind,src=$WORK/hw,dst=/hw,readonly" \
	--mount "type=bind,src=$WORK/film,dst=/film,readonly" \
	--mount "type=bind,src=$BUILDS,dst=/opt,readonly" \
	--mount "type=bind,src=$OUT,dst=/out" \
	-e OUT=/out -e "CARD=$CARD" -e "ROUTE=$ROUTE" -e "OUTPUT=$OUTPUT" -e "PROG=$PROG" -e "ARGS=$ARGS" \
	-e FILM=/film/lr-marked.mkv -e "WAIT=$WAIT" -e HW=/hw -e RIG=/rig -e SKILLS=/skills \
	"$IMAGE" timeout 100 dbus-run-session -- bash /rig/row-inside.sh > /dev/null
docker inspect -f '{{.Id}}' "$C" >> "$CONTAINER_IDS"
status=0
timeout 130 docker start -a "$C" > "$OUT/container.out" 2>&1 || status=$?
docker rm -f "$C" > /dev/null 2>&1 || true
end=$(date -u --iso-8601=seconds)
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$NAME" "$start" "$end" "$CARD" "$ROUTE" "$OUTPUT" "$PROG" "$ARGS" "$status" >> "$ROWS/windows.tsv"
echo "$NAME $start $end exit=$status"
