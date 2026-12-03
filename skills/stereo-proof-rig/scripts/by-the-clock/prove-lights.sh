#!/bin/bash
# prove-lights.sh: the whole proof of the Lights entry in one command (queue row 602): build the entry in the rig image, run the
# reconcile (red), the states and the acts (green), then the verdict. Env as run-case.sh, plus LIGHTS_SRC (the package folder
# sparky-os/packages/sparky-stereo-lights of the build tree) and WORK (where the build and its DESTDIR go; LIGHTS_DIR is WORK/install).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
: "${LIGHTS_SRC:?}" "${WORK:?}" "${IMAGE:?}" "${OUT:?}"
export LIGHTS_DIR=$WORK/install
bash "$LIGHTS_SRC/build-in-rig.sh" "$IMAGE" "$WORK" || { echo "build failed"; exit 1; }
bash "$HERE/cases-reconcile.sh"
bash "$HERE/cases-lights-states.sh"
bash "$HERE/cases-lights-act.sh"
python3 -I "$HERE/verdict.py" "$OUT"
