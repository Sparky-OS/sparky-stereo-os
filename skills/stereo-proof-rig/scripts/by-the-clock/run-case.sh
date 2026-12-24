#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# run-case.sh NAME [VAR=VALUE ...]: one case of the rig in a throwaway container. The case's variables are
# case.sh's (STEPS, LOGIN_LANG, OPENRGB, LIGHTS, SESSION_SCRIPT, LACT); results go to $OUT/NAME.
# Env: DOCKER_HOST, IMAGE (the rig image), OUT (results), LIGHTS_DIR (a DESTDIR install of the Lights entry), FIXTURE (OpenRGB.json
#      and profiles/), SDK_DIR (the folder of openrgb-sdk.py), LACT_SNAPSHOT (upstream's recorded card folder), SESSION_SCRIPT_DIR,
#      CONTAINER_IDS (a file the container's ID is added to), GPU (cdi: the NVIDIA card through CDI, the default; none: no GPU,
#      llvmpipe).
#      KWin's ScreenShot2 needs a GPU it can draw with, so captures come from GPU=cdi; the station's AMD iGPU (renderD128,
#      card0) drives the person's screens and is never given to a case. No other device, no added capability, the network off.
set -euo pipefail
NAME=${1:?case name}; shift
: "${IMAGE:?}" "${OUT:?}" "${CONTAINER_IDS:?}"
RIG=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT/$NAME"; rm -rf "${OUT:?}/${NAME:?}"/*
# the case runs a copy of the rig's scripts taken now: bash reads a script as it runs, so a script saved again during a case
# would break it (measured: a case that ended in "arg: unbound variable" after its measurement)
SNAP=$(mktemp -d "$OUT/.rig-$NAME.XXXXXX"); trap 'rm -rf "$SNAP"' EXIT
cp -a "$RIG/.." "$SNAP/scripts"
envs=(-e CASE=/out/"$NAME" -e RIG=/rig/by-the-clock -e SDK=/sdk/openrgb-sdk.py -e FIXTURE=/fixture)
gpu=()
case "${GPU:-cdi}" in
	# CDI brings the card's nodes (card1, renderD129, with the host's groups) and NVIDIA's EGL and GBM libraries
	cdi) gpu=(--device nvidia.com/gpu=0); envs+=(-e RENDER_GID="$(stat -c %g "$(readlink -f /dev/dri/by-path/pci-0000:01:00.0-render)")") ;;
	none) ;;
	*) echo "GPU=$GPU: cdi or none" >&2; exit 2 ;;
esac
for kv in "$@"; do
	case "$kv" in
		LIGHTS=1) envs+=(-e LIGHTS_ROOT=/lights) ;;
		SESSION_SCRIPT=*) envs+=(-e SESSION_SCRIPT=/session-script/"${kv#SESSION_SCRIPT=}") ;;
		*) envs+=(-e "$kv") ;;
	esac
done
c=tray602-case-$NAME
docker create --name "$c" --ulimit core=1 --cpus 4 --network none "${gpu[@]}" \
	--mount "type=bind,src=$SNAP/scripts,dst=/rig,readonly" --mount "type=bind,src=$OUT,dst=/out" \
	--mount "type=bind,src=${LIGHTS_DIR:?},dst=/lights,readonly" --mount "type=bind,src=${FIXTURE:?},dst=/fixture,readonly" \
	--mount "type=bind,src=${SDK_DIR:?},dst=/sdk,readonly" --mount "type=bind,src=${LACT_SNAPSHOT:?},dst=/lact-snapshot,readonly" \
	--mount "type=bind,src=${SESSION_SCRIPT_DIR:?},dst=/session-script,readonly" \
	"${envs[@]}" "$IMAGE" bash /rig/by-the-clock/case.sh > /dev/null
docker inspect -f '{{.Id}}' "$c" >> "$CONTAINER_IDS"
status=0; timeout 900 docker start -a "$c" > "$OUT/$NAME.log" 2>&1 || status=$?
docker rm -f "$c" > /dev/null
echo "case $NAME: exit $status"
exit "$status"
