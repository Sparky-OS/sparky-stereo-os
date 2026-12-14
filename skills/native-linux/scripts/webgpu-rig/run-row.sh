#!/bin/bash
# The WebGPU rig (row 820): one row in one fresh container. Usage: run-row.sh ROW CARD IMAGE [KEY=VALUE ...]
#   CARD: amd (the render node RENDER, default /dev/dri/renderD128), nvidia (the first NVIDIA card through CDI),
#   none (no device). ICDS=none puts an empty folder over /usr/share/vulkan/icd.d (no Vulkan driver at all).
#   CANDIDATE=/abs/file.js mounts that file read only over the installed defaults/pref/package-prefs.js (a test of a
#   preference file without a build; say so beside the result). Other KEY=VALUE pairs reach session.sh: PAGE, PREFS,
#   STEREO=1, GLENV=zink, HEADLESS=1, CLICK, XRFRAMES, RESULTJS=1, WAIT, NOSHOT=1, WAYLAND_DEBUG_BROWSER=client.
# Env: DOCKER_HOST, OUT_ROOT (rows go to OUT_ROOT/ROW), LOG_DIR (rows-utc.txt: each row's UTC start and end;
# container-ids: each container's ID before it is removed), PREFIX (container names, default webgpu-r-).
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd -P)
SCRIPTS=$(cd "$HERE/../../../stereo-proof-rig/scripts" && pwd -P)
: "${DOCKER_HOST:?your Docker socket}" "${OUT_ROOT:?where the rows go}" "${LOG_DIR:?where the row log goes}"
ROW=${1:?row} CARD=${2:?card} IMAGE=${3:?image}
shift 3
[[ $ROW =~ ^[a-z0-9-]+$ ]] || { echo "row name: lower-case letters, digits, hyphens" >&2; exit 2; }
OUTDIR=$OUT_ROOT/$ROW
rm -rf "$OUTDIR" && mkdir -p "$OUTDIR" "$OUT_ROOT/.empty-icd" "$LOG_DIR"
RENDER=${RENDER:-/dev/dri/renderD128}
dev=()
case $CARD in
    amd) dev=(--device "$RENDER" --group-add "$(stat -c %g "$RENDER")") ;;
    nvidia) dev=(--device nvidia.com/gpu=0 --group-add "$(stat -c %g "$RENDER")") ;;
    none) ;;
    *) echo "card: amd, nvidia or none" >&2; exit 2 ;;
esac
envs=(-e "ROW=$ROW")
for kv in "$@"; do
    [[ $kv =~ ^[A-Z_]+= ]] || { echo "not KEY=VALUE: $kv" >&2; exit 2; }
    [ "$kv" = ICDS=none ] && { dev+=(-v "$OUT_ROOT/.empty-icd":/usr/share/vulkan/icd.d:ro); continue; }
    if [[ $kv =~ ^CANDIDATE=(/.+)$ ]]; then
        dev+=(-v "${BASH_REMATCH[1]}":/usr/lib/sparky-stereo-browser/defaults/pref/package-prefs.js:ro)
        continue
    fi
    envs+=(-e "$kv")
done
name=${PREFIX:-webgpu-r-}$ROW
start=$(date -u --iso-8601=seconds)
docker run -d --name "$name" --pull=never --ulimit core=1 --cpus 4 --memory 16g --shm-size 2g --platform linux/amd64 \
    --network none --user 1000:1000 "${dev[@]}" "${envs[@]}" \
    -v "$HERE":/rig:ro -v "$HERE/..":/rig-extra:ro \
    -v "$SCRIPTS/capture.py":/rig-lib/capture.py:ro -v "$SCRIPTS/web-cad-viewer/marionette.py":/rig-lib/marionette.py:ro \
    -v "$OUTDIR":/out "$IMAGE" dbus-run-session -- bash /rig/session.sh > /dev/null
status=$(timeout 600 docker wait "$name" || { docker stop -t 5 "$name" > /dev/null; echo timeout; })
end=$(date -u --iso-8601=seconds)
docker inspect -f '{{.Id}}' "$name" >> "$LOG_DIR/container-ids"
docker logs "$name" > "$OUTDIR/container.log" 2>&1 || true
docker rm "$name" > /dev/null
printf '%s\t%s\t%s\t%s\t%s\texit %s\n' "$ROW" "$CARD" "$IMAGE" "$start" "$end" "$status" >> "$LOG_DIR/rows-utc.txt"
echo "$ROW $CARD $start $end exit $status"
