#!/bin/bash
# build-variety.sh WORK [STEREO3D]: variety 0.9.2-1+stereo3d${STEREO3D:-5}+lc1 by catalogue-rebuilds/build.sh from the published +stereo3d2+lc1
# source: the code half patches/variety-order677.patch (the fork's order677 over 824ec51, po excluded, tests included),
# the catalogues variety-order677-catalogues.patch, and the new account's autostart entry placed by the packaging.
# Environment: DOCKER_HOST, CONTAINER_IDS, PREFIX; BUILD_TREE (a clone of the build repository, default the lane's
# src/build), SCRATCH (the lane's scratch, which holds archive/ and gets prev-variety/), PUBLISHED (the published tree),
# BUILD_IMAGE (the builder image).
set -euo pipefail
L=$(cd "$(dirname "$0")/.." && pwd)
S=${SCRATCH:?the lane scratch folder}; B=${BUILD_TREE:-$L/src/build}
export SPARKY_PUBLISHED_TREE=${PUBLISHED:?the published tree} SPARKY_LC_ARCHIVE_DIR=$S/archive SPARKY_BUILD_IMAGE=${BUILD_IMAGE:?the builder image}
export CODE_PATCH=packages/catalogue-rebuilds/patches/variety-order677.patch
export INSTALL_PACKAGE=variety INSTALL_ADD="skel/autostart/variety.desktop etc/skel/.config/autostart"
C=$B/sparky-os/packages/catalogue-rebuilds
P=$SPARKY_PUBLISHED_TREE/pool/main/v/variety
mkdir -p "$S/prev-variety"
cp -n "$P"/*_all.deb "$S/prev-variety/" 2>/dev/null || true
exec bash "$C/build.sh" "$1" "$P" variety_0.9.2-1+stereo3d2+lc1.dsc "$S/prev-variety" "$C/entries/variety_0.9.2-1+stereo3d${2:-5}.txt" variety-order677-catalogues.patch
