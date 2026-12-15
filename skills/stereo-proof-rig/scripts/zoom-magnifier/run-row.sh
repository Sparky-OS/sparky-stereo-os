#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# run-row.sh IMAGE CARD CASE SCALE VARIANT OUTDIR: one row of Zoom and Magnifier proof (row 824), a fresh login in a container of
# its own (../login-splash/run-case.sh), then the measurement (zm_levels.py) into OUTDIR/levels.json (and, for beside-zoom,
# zm_beside.py into OUTDIR/beside.json).
#   IMAGE a login rig image with the KWin to test (../login-splash/mkrig.sh); CARD amd or nvidia; CASE a case of zm-probe.sh
#   (zoom, zoom-menu, zoom-film, mag, 2d-zoom, 2d-mag, mixed-zoom, mixed-mag, beside-zoom); SCALE 1 or 1.25; VARIANT default, screen (the
#   Magnifier's Depth 0) or limits (the person's limits 20 behind and 8 in front).
# Env: DOCKER_HOST (your own socket), NAME_PREFIX (container names), RIG_BIN (a folder with fakeinput, ../build-fakeinput.sh).
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
image=${1:?image}; card=${2:?amd|nvidia}; case=${3:?case}; scale=${4:-1}; variant=${5:-default}; out=$(mkdir -p "${6:?outdir}" && cd "$6" && pwd)
export NAME_PREFIX=${NAME_PREFIX:-zoom-rig} RENDER_GROUP=${RENDER_GROUP:-125} CASE_TIMEOUT=${CASE_TIMEOUT:-200}
[[ $card == nvidia ]] && export CARD=nvidia || unset CARD
export RUN_MOUNTS="${RIG_BIN:?folder with fakeinput}:/rig-bin:ro"
effect=zoom; [[ $case == *mag* ]] && effect=magnifier
modes=3d; outputs=1
[[ $case == 2d-* ]] && modes=2d
[[ $case == mixed-* || $case == beside-* ]] && { modes="3d 2d"; outputs=2; }
args=(PROBE="$case" MODES="$modes" OUTPUTS="$outputs" SCALE="$scale" W=1920 H=1080 SETTLE=3 NOSHOT=1 EFFECT="$effect"
	USER_SETUP=/rig-scripts/zoom-magnifier/zm-setup.sh DESKTOP_PROBE=/rig-scripts/zoom-magnifier/zm-probe.sh)
case $variant in
default) ;;
screen) args+=(MAG_DEPTH=0) ;;
limits) args+=(POPPED=8 SUNK=20) ;;
*) echo "unknown variant $variant" >&2; exit 2 ;;
esac
started=$(date -u +%Y-%m-%dT%H:%M:%SZ)
status=0
bash "$here/../login-splash/run-case.sh" "$image" "$out" "${args[@]}" || status=$?
ended=$(date -u +%Y-%m-%dT%H:%M:%SZ)
python3 -I -c 'import json, sys; json.dump(dict(zip(["image", "card", "case", "scale", "variant", "modes", "utc_start", "utc_end", "status"], sys.argv[1:])), open(sys.argv[-1], "w"), indent=1)' \
	"$image" "$card" "$case" "$scale" "$variant" "$modes" "$started" "$ended" "$status" "$out/meta.json"
python3 -I "$here/zm_levels.py" "$out" > "$out/levels.json"
[[ $case == beside-* ]] && python3 -I "$here/zm_beside.py" "$out" > "$out/beside.json"
echo "$case $card $scale $variant: status $status, UTC $started to $ended"
exit "$status"
