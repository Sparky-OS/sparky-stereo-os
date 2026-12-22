#!/bin/bash
# Build the two-encodes harness on the rig image, against the image's KPipeWire, with KPipeWire's own screencasting helper from
# its tests (KPW_TESTS_SRC: a KPipeWire source tree of the same version); into $RIG_SCRATCH/build2/twoenc-build.
# Usage: RIG_SCRATCH=DIR KPW_TESTS_SRC=DIR DOCKER_HOST=... [RIG_IMAGE=dlna-rig:1] [RIG_PREFIX=dlna-rig] build.sh LOG
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
S=${RIG_SCRATCH:?a folder for the runs and the builds}
KPW=$(realpath -e "${KPW_TESTS_SRC:?a KPipeWire source tree}")
: "${DOCKER_HOST:?the Docker socket}"
LOG=${1:?log}
NAME=${RIG_PREFIX:-dlna-rig}-build-twoenc-$(date -u +%H%M%S)
SRC=$S/build2/twoenc-src
rm -rf "$SRC" && mkdir -p "$SRC"
cp "$HERE/twoenc.cpp" "$HERE/CMakeLists.txt" "$KPW/tests/screencasting.cpp" "$KPW/tests/screencasting.h" "$SRC/"
# screencasting.cpp includes a header KPipeWire generates at its own build and uses nothing of it
mkdir "$SRC/stub" && echo '#pragma once' > "$SRC/stub/logging.h"
echo "harness sources: $(cd "$SRC" && sha256sum twoenc.cpp CMakeLists.txt screencasting.cpp screencasting.h | sha256sum | cut -c1-16)" > "$LOG"
RC=0
timeout 600 docker run --name "$NAME" --pull=never --ulimit core=1 --cpus 4 --network none -v "$SRC:/src:ro" -v "$S/build2":/out "${RIG_IMAGE:-dlna-rig:1}" bash -c '
  set -e; rm -rf /out/twoenc-build
  cmake -S /src -B /out/twoenc-build -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo > /out/twoenc-configure.log 2>&1
  ninja -C /out/twoenc-build > /out/twoenc-build.log 2>&1 || { tail -30 /out/twoenc-build.log; exit 1; }
  sha256sum /out/twoenc-build/twoenc; chown -R '"$(id -u):$(id -g)"' /out/twoenc-build' >> "$LOG" 2>&1 || RC=$?
docker rm "$NAME" > /dev/null 2>&1
echo "build twoenc exit $RC" >> "$LOG"
exit $RC
