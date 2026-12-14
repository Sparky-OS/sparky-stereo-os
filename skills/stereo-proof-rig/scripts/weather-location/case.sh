#!/bin/bash
# SPDX-License-Identifier: MIT
# case.sh IMAGE OUTDIR [VAR=VALUE ...]: one fresh Plasma login in a container of its own (root.sh as root: the system bus,
# GeoClue with a stand-in place, the recorded BBC stand-in; then the person's startplasma-wayland login with probe.sh).
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not (stereo-proof-rig, the crash trap).
# Env: RECORDINGS (folder of the provider's recorded answers, rec-*.json), RIG_SCRIPTS (the stereo-proof-rig scripts folder,
# default ..), CARD=amd|nvidia (KWin's render node; RENDER_GROUP for nvidia) or none (no ScreenShot2: KWin falls back to
# QPainter), RUN_MOUNTS="SRC:DST[:ro] ...", ROWS_UTC (a file the row's UTC start and end are appended to), CONTAINER_IDS
# (a file the container's id is appended to before it is removed), CASE_TIMEOUT (seconds, default 240), NETWORK.
# BBC=real takes Docker's bridge network; every other row runs with --network none.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
RIG=${RIG_SCRIPTS:-$(cd "$HERE/.." && pwd)}
IMG=$1; OUT=$(mkdir -p "$2" && cd "$2" && pwd); shift 2
envs=(); for kv in "$@"; do envs+=(-e "$kv"); done
net=(--network none)
case " $* " in *" BBC=real "*) net=(--network bridge) ;; esac
# NETWORK: a Docker network of the caller's (an internal one whose only way out is allowlist-proxy.py)
if [ -n "${NETWORK:-}" ]; then net=(--network "$NETWORK"); fi
gpu=()
case "${CARD:-amd}" in
amd) node=/dev/dri/renderD128; gpu=(--device "$node" --group-add "$(stat -c %g "$node")" -e "RENDER_GID=$(stat -c %g "$node")") ;;
nvidia) gpu=(--device nvidia.com/gpu=0 --group-add "${RENDER_GROUP:?}" -e "RENDER_GID=$RENDER_GROUP" -e __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json) ;;
*) ;;
esac
mounts=(); for m in ${RUN_MOUNTS:-}; do IFS=: read -r a b c <<< "$m"; mounts+=(--mount "type=bind,src=$a,dst=$b${c:+,readonly}"); done
name=${NAME_PREFIX:-weather-rig}-case-$$
start=$(date -u +%FT%TZ)
status=0
docker run --name "$name" --pull=never --ulimit core=1 "${net[@]}" --cap-add SYS_NICE --cap-add NET_ADMIN --cpus 4 \
	"${gpu[@]}" --mount "type=bind,src=$HERE,dst=/rig,readonly" --mount "type=bind,src=$RIG,dst=/rig-scripts,readonly" \
	--mount "type=bind,src=${RECORDINGS:?folder of recorded answers},dst=/rec,readonly" --mount "type=bind,src=$OUT,dst=/case" \
	"${mounts[@]}" "${envs[@]}" "$IMG" timeout "${CASE_TIMEOUT:-240}" bash /rig/root.sh > "$OUT/container.log" 2>&1 || status=$?
end=$(date -u +%FT%TZ)
if [ -n "${CONTAINER_IDS:-}" ]; then docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS" 2>/dev/null || true; fi
docker rm "$name" > /dev/null 2>&1 || true
if [ -n "${ROWS_UTC:-}" ]; then printf '%s %s %s card=%s image=%s status=%s %s\n' "$start" "$end" "$(basename "$OUT")" "${CARD:-amd}" "$IMG" "$status" "$*" >> "$ROWS_UTC"; fi
exit "$status"
