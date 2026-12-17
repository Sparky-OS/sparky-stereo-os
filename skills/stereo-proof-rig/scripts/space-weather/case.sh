#!/bin/bash
# SPDX-License-Identifier: MIT
# case.sh IMAGE OUTDIR [VAR=VALUE ...]: one fresh Plasma login for the space weather rows (queue row 857), in a container of
# its own with no network: root.sh as root (a system bus with a stand-in NetworkManager, NOAA's two addresses answered from
# the study's samples, the BBC's weather broker answered for a public place), then the person's startplasma-wayland login
# with probe.sh. A core limit of exactly 1 suppresses the piped core helper (stereo-proof-rig, the crash trap).
# Env: PKG_TESTS (the sparky-stereo-spaceweather source's tests folder: noaa-standin.py and the fixtures), RIG_SCRIPTS
# (default ..), CARD=amd|nvidia|none, ROWS_UTC, CONTAINER_IDS, CASE_TIMEOUT (default 240), NAME_PREFIX, RIG_BIN,
# VERDICT (a program given OUTDIR that prints the row's one-line verdict, PASS or FAIL first, and exits 0 on PASS).
# The last line printed is the row's verdict: "VERDICT ROW: PASS ...", "VERDICT ROW: FAIL ..." or, when the probe never
# reached its end, "VERDICT ROW: FAIL did not finish"; the exit status follows it.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
RIG=${RIG_SCRIPTS:-$(cd "$HERE/.." && pwd)}
IMG=$1; OUT=$(mkdir -p "$2" && cd "$2" && pwd); shift 2
envs=(); for kv in "$@"; do envs+=(-e "$kv"); done
# RIG_BIN: a folder with fakeinput (../build-fakeinput.sh), mounted as /rig-bin for the HOVER rows
bin=(); if [ -n "${RIG_BIN:-}" ]; then bin=(--mount "type=bind,src=$RIG_BIN,dst=/rig-bin,readonly"); fi
gpu=()
case "${CARD:-amd}" in
amd) node=/dev/dri/renderD128; gpu=(--device "$node" --group-add "$(stat -c %g "$node")" -e "RENDER_GID=$(stat -c %g "$node")") ;;
nvidia) gpu=(--device nvidia.com/gpu=0 --group-add "${RENDER_GROUP:?}" -e "RENDER_GID=$RENDER_GROUP" -e __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json) ;;
*) ;;
esac
name=${NAME_PREFIX:-space-weather-rig}-case-$$
start=$(date -u +%FT%TZ)
status=0
docker run --name "$name" --pull=never --ulimit core=1 --network none --cap-add SYS_NICE --cap-add NET_ADMIN --cpus 4 \
	"${gpu[@]}" --mount "type=bind,src=$HERE,dst=/rig,readonly" --mount "type=bind,src=$RIG,dst=/rig-scripts,readonly" \
	--mount "type=bind,src=${PKG_TESTS:?the sparky-stereo-spaceweather tests folder},dst=/pkgtests,readonly" \
	--mount "type=bind,src=$OUT,dst=/case" "${bin[@]}" "${envs[@]}" "$IMG" timeout "${CASE_TIMEOUT:-240}" bash /rig/root.sh > "$OUT/container.log" 2>&1 || status=$?
end=$(date -u +%FT%TZ)
if [ -n "${CONTAINER_IDS:-}" ]; then docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS" 2>/dev/null || true; fi
docker rm "$name" > /dev/null 2>&1 || true
if [ -n "${ROWS_UTC:-}" ]; then printf '%s %s %s card=%s image=%s status=%s %s\n' "$start" "$end" "$(basename "$OUT")" "${CARD:-amd}" "$IMG" "$status" "$*" >> "$ROWS_UTC"; fi
row=$(basename "$OUT")
if [ ! -e "$OUT/login/probe/done.txt" ]; then
	echo "VERDICT $row: FAIL did not finish (container status $status; the probe never reached its end: $OUT/container.log)"
	exit 3
fi
if [ -z "${VERDICT:-}" ]; then
	echo "VERDICT $row: finished, container status $status, no check given (VERDICT): $OUT"
	exit "$status"
fi
verdict_status=0
line=$("$VERDICT" "$OUT" 2> "$OUT/verdict-errors.txt") || verdict_status=$?
echo "VERDICT $row: ${line:-FAIL the check printed nothing ($OUT/verdict-errors.txt)}"
[ "$status" = 0 ] || verdict_status=$status
exit "$verdict_status"
