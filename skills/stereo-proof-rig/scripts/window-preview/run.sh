#!/bin/bash
# SPDX-License-Identifier: MIT
# run.sh IMAGE NAME OUTDIR [ENV=VALUE ...] [-- extra docker args] (row 1309): one rig session (session.sh) in IMAGE, as
# uid 1000, no network, the NVIDIA card through CDI unless GPU=mesa (RENDER_NODE alone) or GPU=none (Mesa's llvmpipe; KWin then cancels every capture,
# see login-splash.md), with `timeout` around it, the UTC start and end and the row's verdict line (verdict.sh) in OUTDIR/run.log.
# RIG is the folder mounted at /rig: session.sh, scenarios.sh, entries.py, portal-ask.py and preview-window.qml from here,
# bin/ (what build-tools.sh builds: wpclient, fakeinput, output-frame, hide-stereo.so, refuse-shim.so, wlcount.so,
# wp1309-shim.so; winrec) and tools/ (capture.py, kwin_script.py, kwin_windows.py from ../). DOCKER_HOST is yours to set.
set -uo pipefail
RIG=${RIG:?the folder holding session.sh, entries.py, bin/ and tools/}
IMAGE=$1; NAME=$2; OUTDIR=$3; shift 3
envs=(); dargs=()
while [ $# -gt 0 ]; do case $1 in --) shift; dargs=("$@"); break ;; *) envs+=(-e "$1"); shift ;; esac; done
if [ "${GPU:-nvidia}" = none ]; then
	gpu=(-e LIBGL_ALWAYS_SOFTWARE=1)
elif [ "${GPU:-nvidia}" = mesa ]; then
	# a Mesa card by its render node alone, for the final rows once each; if it drives your screens, no loops on it
	gpu=(--device "${RENDER_NODE:?the render node}" --group-add "$(stat -c %g "$RENDER_NODE")" --cap-add SYS_NICE)
else
	# RENDER_NODE: the NVIDIA card's render node, whose group the container joins (never the node that drives your screens)
	gpu=(--device nvidia.com/gpu=0 --group-add "$(stat -c %g "${RENDER_NODE:?the NVIDIA card render node}")" --cap-add SYS_NICE)
fi
mkdir -p "$OUTDIR"
echo "START $(date -u --iso-8601=seconds) $NAME $IMAGE GPU=${GPU:-nvidia}" | tee -a "$OUTDIR/run.log"
timeout "${RUN_TIMEOUT:-420}" docker run --rm --name "$NAME" --pull=never --ulimit core=1 --platform linux/amd64 --cpus 4 --network none \
	--user 1000:1000 --shm-size 512m "${gpu[@]}" -e HOME=/home/person -e OUT=/out -e BIN=/rig/bin -e TOOLS=/rig/tools "${envs[@]}" \
	--mount "type=bind,src=$RIG,dst=/rig,readonly" --mount "type=bind,src=$OUTDIR,dst=/out" "${dargs[@]}" \
	"$IMAGE" dbus-run-session -- bash /rig/session.sh > "$OUTDIR/docker.log" 2>&1
rc=$?
echo "END $(date -u --iso-8601=seconds) $NAME rc=$rc" | tee -a "$OUTDIR/run.log"
"$(dirname "$0")/verdict.sh" "$OUTDIR" || rc=1
exit $rc
