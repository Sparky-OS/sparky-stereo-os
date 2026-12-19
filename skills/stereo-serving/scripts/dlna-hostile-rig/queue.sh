#!/bin/bash
set -u
export DOCKER_HOST=${DOCKER_HOST:?the Docker socket}
S=${RIG_SCRATCH:?the builds folder}
L=${RIG_DIR:?the evidence folder}
HERE=$(cd "$(dirname "$0")" && pwd)
name=${RIG_PREFIX:-dlna-rig}-queue-$(date -u +%H%M%S)
BUILD=${THROW_BUILD:-throw-build}
SOURCE=${THROW_COPY:-throw-src}
cat "$S/build2/throw-usr-install/BUILT-FROM"
timeout 90 docker run --name "$name" --network none --pull=never --ulimit core=1 --cpus 2 -v "$HERE:/test:ro" -v "$S/build2:/out:ro" -v "$S/build2/$SOURCE:/throw:ro" -e BUILD="$BUILD" "${RIG_IMAGE:-dlna-rig:1}" bash -ec '
cp -a /out/kpw-install/. /
ldconfig
cd "/out/$BUILD"
ninja -t commands bin/sparky-stereo-throwd >/tmp/build
grep " -c /throw/src/main.cpp" /tmp/build | sed "s@ -MD .*@ -I/throw/src -fno-access-control -c /test/queue.cpp -o /tmp/test.o@" | bash -e
tail -1 /tmp/build | sed "s@src/CMakeFiles/sparky-stereo-throwd.dir/main.cpp.o@/tmp/test.o@;s@-o bin/sparky-stereo-throwd@-o /tmp/test@" | bash -e
/tmp/test'
rc=$?
docker inspect -f '{{.Id}}' "$name" >> "$L/.container-ids"
docker rm "$name"
exit $rc
