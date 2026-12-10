#!/bin/bash
# build-psw.sh WORK [REVISION]: plasma-stereo-wallpaper 0.1.1-${REVISION:-4}+lc1 by catalogue-rebuilds/build.sh from the published
# 0.1.1-2+lc1 source (whose series already ends in the translations, order46b), with the code half after them
# (patches/plasma-stereo-wallpaper-order677.patch), the build dependencies of its C++ part and the binary made
# architecture dependent; the link gate resolves against the public archives plus the published edition tree (file:/repo
# in the archive folder's sources.json). Environment: DOCKER_HOST, CONTAINER_IDS, PREFIX; SCRATCH (the lane's scratch,
# with archive/ and prev-psw/, the published 0.1.1-2 packages), PUBLISHED (the published tree), BUILD_IMAGE, BUILD_TREE.
set -euo pipefail
L=$(cd "$(dirname "$0")/.." && pwd)
S=${SCRATCH:?the lane scratch folder}; B=${BUILD_TREE:-$L/src/build}
export SPARKY_PUBLISHED_TREE=${PUBLISHED:?the published tree} SPARKY_LC_ARCHIVE_DIR=$S/archive SPARKY_BUILD_IMAGE=${BUILD_IMAGE:?the builder image}
export CODE_PATCH=packages/catalogue-rebuilds/patches/plasma-stereo-wallpaper-order677.patch
export BUILD_DEPENDS_ADD="qt6-base-dev, qt6-declarative-dev, libstereo-policy-dev (>= 1.14.0), libstereo-layer-dev (>= 1.24.0), zlib1g-dev, pkgconf"
export ARCH_PACKAGE=plasma-wallpaper-stereo-image ARCH_SET=any
C=$B/sparky-os/packages/catalogue-rebuilds
P=$SPARKY_PUBLISHED_TREE/pool/main/p/plasma-stereo-wallpaper
mkdir -p "$S/prev-psw"
cp -n "$P"/*.deb "$S/prev-psw/" 2>/dev/null || true
exec bash "$C/build.sh" "$1" "$P" plasma-stereo-wallpaper_0.1.1-2+lc1.dsc "$S/prev-psw" "$C/entries/plasma-stereo-wallpaper_0.1.1-${2:-4}.txt" -
