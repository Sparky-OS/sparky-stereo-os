#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# run-case.sh NAME [VAR=VALUE ...]: one case of the rig in a throwaway container (queue row 602). The case's variables are
# case.sh's (STEPS, LOGIN_LANG, OPENRGB, LIGHTS, SESSION_SCRIPT, LACT); results go to $OUT/NAME.
# Env: DOCKER_HOST, IMAGE (the rig image), OUT (results), LIGHTS_DIR (a DESTDIR install of the Lights entry), FIXTURE (OpenRGB.json
#      and profiles/), SDK_DIR (the folder of openrgb-sdk.py), LACT_SNAPSHOT (upstream's recorded card folder), SESSION_SCRIPT_DIR,
#      CONTAINER_IDS (the lane's .container-ids). The render node is given for KWin's ScreenShot2 (no capture is possible without
#      one); no other device, no added capability, the network off.
set -euo pipefail
NAME=${1:?case name}; shift
: "${IMAGE:?}" "${OUT:?}" "${CONTAINER_IDS:?}"
RIG=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT/$NAME"; rm -rf "${OUT:?}/${NAME:?}"/*
# the case runs a copy of the rig's scripts taken now: bash reads a script as it runs, so a script saved again during a case
# would break it (measured: a case that ended in "arg: unbound variable" after its measurement)
SNAP=$(mktemp -d "$OUT/.rig-$NAME.XXXXXX"); trap 'rm -rf "$SNAP"' EXIT
cp -a "$RIG/.." "$SNAP/scripts"
envs=(-e CASE=/out/"$NAME" -e RIG=/rig/by-the-clock -e SDK=/sdk/openrgb-sdk.py -e FIXTURE=/fixture -e RENDER_GID="$(stat -c %g /dev/dri/renderD128)")
for kv in "$@"; do
	case "$kv" in
		LIGHTS=1) envs+=(-e LIGHTS_ROOT=/lights) ;;
		SESSION_SCRIPT=*) envs+=(-e SESSION_SCRIPT=/session-script/"${kv#SESSION_SCRIPT=}") ;;
		*) envs+=(-e "$kv") ;;
	esac
done
c=tray602-case-$NAME
docker create --name "$c" --ulimit core=1 --cpus 4 --network none --device /dev/dri/renderD128 \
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
