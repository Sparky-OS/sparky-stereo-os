#!/bin/bash
# Row 888, step 5: build the two-encodes harness in a td888- container, against the rig image's KPipeWire +stereo3d20.
# The screencasting helper comes from KPipeWire's own tests at the published +20 source (kpw-work 5237a59).
# Usage: build.sh LOG
set -u
L=${RIG_DIR:?a folder for the evidence and the container ids}
RIG_SCRIPTS=${RIG_SCRIPTS:-$(cd "$(dirname "$0")/.." && pwd)}
S=${RIG_SCRATCH:?a folder for the runs and the builds}
export DOCKER_HOST=${DOCKER_HOST:?the Docker socket}
LOG=${1:?log}
NAME=td888-build-twoenc-$(date -u +%H%M%S)
SRC=$S/build2/twoenc-src
rm -rf "$SRC" && mkdir -p "$SRC/stub"
cp $RIG_SCRIPTS/twoenc/twoenc.cpp $RIG_SCRIPTS/twoenc/CMakeLists.txt "$SRC/"
git -C $S/kpw-work show 5237a59:tests/screencasting.cpp > "$SRC/screencasting.cpp"
git -C $S/kpw-work show 5237a59:tests/screencasting.h > "$SRC/screencasting.h"
printf '// row 888: KPipeWire generates logging.h at build time; the screencasting helper uses none of its categories\n#pragma once\n' > "$SRC/stub/logging.h"
{
    echo "build twoenc in $NAME, start $(date -u --iso-8601=seconds)"
    echo "harness sources: $(cd "$SRC" && sha256sum twoenc.cpp CMakeLists.txt screencasting.cpp screencasting.h | sha256sum | cut -c1-16); kpw-work 5237a59 (+stereo3d20) tests"
} > "$LOG"
RC=0
timeout 600 docker run --name $NAME --pull=never --ulimit core=1 --cpus 4 --network none -v "$SRC:/src:ro" -v $S/build2:/out td888-rig:2 bash -c '
  set -e
  dpkg-query -W libkpipewire-dev
  rm -rf /out/twoenc-build && mkdir -p /out/twoenc-build && cd /out/twoenc-build
  cmake -S /src -B . -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo > cmake.log 2>&1 || { tail -40 cmake.log; exit 1; }
  ninja 2>&1 | tail -15
  sha256sum twoenc; chown -R 1000:1000 /out/twoenc-build' >> "$LOG" 2>&1 || RC=$?
docker inspect -f '{{.Id}}' $NAME >> $L/.container-ids 2>/dev/null
docker rm $NAME > /dev/null 2>&1
echo "build twoenc exit $RC, end $(date -u --iso-8601=seconds)" >> "$LOG"
exit $RC
