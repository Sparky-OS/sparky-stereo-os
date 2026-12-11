#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# SPDX-License-Identifier: MIT
# run685.sh IMAGE OUTDIR [VAR=VALUE ...]: one fresh login of queue row 685 (the skill's login-splash/login.sh with
# DESKTOP_PROBE=/rig685/panel-probe.sh) in a container of its own, KWin on the NVIDIA card through CDI and the session's
# programs on Mesa's software renderer (the AMD card drives the person's screens and is left alone), bounded by timeout.
# Adapted from stereo-proof-rig/scripts/login-splash/run-case.sh; it removes nothing: OUTDIR must be new, and the
# account's home stays in OUTDIR/home (the seed for a later upgrade row, through CONFIG_SEED). Writes OUTDIR/row.txt
# (UTC start and end, the load, the exit) and OUTDIR/container-id. RUN_MOUNTS="SRC:DST[:ro] ...".
# Env: DOCKER_HOST, SKILL_SCRIPTS (the skill's stereo-proof-rig/scripts), CONTAINER_IDS, RENDER_GROUP (the NVIDIA render
# node's group inside a container), CASE_TIMEOUT (default 180).
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
IMG=$1; mkdir "$2"; OUT=$(cd "$2" && pwd); shift 2
: "${SKILL_SCRIPTS:?}" "${CONTAINER_IDS:?}" "${RENDER_GROUP:?}"
envs=(); for kv in "$@"; do envs+=(-e "$kv"); done
mounts=(); for m in ${RUN_MOUNTS:-}; do IFS=: read -r a b c <<< "$m"; mounts+=(--mount "type=bind,src=$a,dst=$b${c:+,readonly}"); done
start=$(date -u +%FT%TZ); load0=$(cut -d' ' -f1-3 /proc/loadavg)
rc=0
docker run --cidfile "$OUT/container-id" --rm --pull=never --name "pt685-row-$$" --ulimit core=1 --network none \
	--cap-add SYS_NICE --cpus 4 --device nvidia.com/gpu=0 --group-add "$RENDER_GROUP" -e LIBGL_ALWAYS_SOFTWARE=1 \
	-e __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json --user "$(id -u):$(id -g)" \
	--mount "type=bind,src=$SKILL_SCRIPTS,dst=/rig-scripts,readonly" --mount "type=bind,src=$HERE,dst=/rig685,readonly" \
	--mount "type=bind,src=$OUT,dst=/case" "${mounts[@]}" \
	-e CASE=/case -e DESKTOP_PROBE=/rig685/panel-probe.sh "${envs[@]}" "$IMG" \
	timeout "${CASE_TIMEOUT:-180}" bash /rig-scripts/login-splash/login.sh || rc=$?
[ ! -s "$OUT/container-id" ] || { cat "$OUT/container-id"; echo; } >> "$CONTAINER_IDS"
end=$(date -u +%FT%TZ); load1=$(cut -d' ' -f1-3 /proc/loadavg)
printf 'image %s\nstart %s load %s\nend %s load %s\nexit %s\nvars %s\n' "$IMG" "$start" "$load0" "$end" "$load1" "$rc" "$*" > "$OUT/row.txt"
exit "$rc"
