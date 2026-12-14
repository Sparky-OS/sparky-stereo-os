#!/bin/bash
# SPDX-License-Identifier: MIT
# matrix.sh PASS: every row (row 819), one fresh container each, grouped by card. Writes ROWS=WORK/rows-PASS; images PREFIX-rig:edition-1 and PREFIX-rig:debian-1.
# Variants: b7 (b7fb3e2, its default), head (bc866bd, its default), head-stereo (bc866bd with --stereo),
# ours (the edition's published bino, the control). Edition image on a 3D output for the cards and routes;
# a 2D output for his three variants on AMD; plain Debian testing (no 3D twin exists there) for his three variants.
set -u
PASS=${1:?}
HERE=$(cd "$(dirname "$0")" && pwd)
: "${WORK:?}" "${PREFIX:?}"
export ROWS=$WORK/rows-$PASS WAIT=${WAIT:-12}
mkdir -p "$ROWS"
prog() { case $1 in b7) echo /opt/bino-b7fb3e2/bin/bino ;; head|head-stereo) echo /opt/bino-head/bin/bino ;; ours) echo /usr/bin/bino ;; esac; }
args() { [ "$1" = head-stereo ] && echo --stereo || true; }
row() { # IMAGEKIND CARD ROUTE OUTPUT VARIANT
	local kind=$1 card=$2 route=$3 output=$4 v=$5
	BUILDS=$WORK/builds-$kind timeout 165 "$HERE/run-row.sh" "$kind-$card-$route-$output-$v" "$PREFIX-rig:$kind-1" \
		"$card" "$route" "$output" "$(prog "$v")" "$(args "$v")" || echo "row $kind-$card-$route-$output-$v: launcher exit $?"
}
echo "matrix $PASS start $(date -u --iso-8601=seconds)"
for card in amd nvidia-zink nvidia-own; do
	echo "card $card start $(date -u --iso-8601=seconds)"
	for route in wayland x11; do
		for v in b7 head head-stereo ours; do row edition "$card" "$route" 3d "$v"; done
	done
	if [ "$card" = amd ]; then
		for route in wayland x11; do for v in b7 head head-stereo; do row edition amd "$route" 2d "$v"; done; done
	fi
	if [ "$card" != nvidia-zink ]; then
		for route in wayland x11; do for v in b7 head head-stereo; do row debian "$card" "$route" 2d "$v"; done; done
	fi
	echo "card $card end $(date -u --iso-8601=seconds)"
done
echo "matrix $PASS end $(date -u --iso-8601=seconds)"
echo MATRIXDONE
