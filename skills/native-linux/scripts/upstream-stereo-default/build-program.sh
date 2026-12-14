#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# SPDX-License-Identifier: MIT
# build-bino.sh IMAGE COMMIT PREFIX_NAME: build upstream Bino at COMMIT, unchanged, in a container of IMAGE, into
# BUILDS/PREFIX_NAME (CMake Release, four threads). The source is a git worktree export of the read-only clone.
set -euo pipefail
IMAGE=${1:?}; COMMIT=${2:?}; PREFIX_NAME=${3:?}
: "${WORK:?}" "${PREFIX:?}" "${CONTAINER_IDS:?}" "${DOCKER_HOST:?}" "${SOURCE_CLONE:?a read-only clone of the program}"
BUILDS=${BUILDS:?}
SRC=$WORK/src-$PREFIX_NAME; rm -rf "$SRC" "$BUILDS/$PREFIX_NAME" "$WORK/build-$PREFIX_NAME"; mkdir -p "$SRC" "$BUILDS/$PREFIX_NAME" "$WORK/build-$PREFIX_NAME"
git -C "$SOURCE_CLONE" archive "$COMMIT" | tar -x -C "$SRC"
git -C "$SOURCE_CLONE" rev-parse "$COMMIT" > "$BUILDS/$PREFIX_NAME/COMMIT"
C=$PREFIX-build-$PREFIX_NAME
docker create --name "$C" --pull=never --ulimit core=1 --platform linux/amd64 --cpus 4 --network none --user 1000:1000 \
	--mount "type=bind,src=$SRC,dst=/src,readonly" --mount "type=bind,src=$WORK/build-$PREFIX_NAME,dst=/build" \
	--mount "type=bind,src=$BUILDS/$PREFIX_NAME,dst=/opt/$PREFIX_NAME" "$IMAGE" sh -c "
set -e
cmake -S /src -B /build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/opt/$PREFIX_NAME > /build/configure.log 2>&1
cmake --build /build -j4 > /build/build.log 2>&1
cmake --install /build > /build/install.log 2>&1
ldd /opt/$PREFIX_NAME/bin/bino > /build/ldd.txt" > /dev/null
docker inspect -f '{{.Id}}' "$C" >> "$CONTAINER_IDS"
status=0; timeout 1500 docker start -a "$C" || status=$?
docker rm -f "$C" > /dev/null 2>&1 || true
cp "$WORK/build-$PREFIX_NAME/configure.log" "$WORK/build-$PREFIX_NAME/ldd.txt" "$BUILDS/$PREFIX_NAME/" 2>/dev/null || true
tail -3 "$WORK/build-$PREFIX_NAME/build.log" > "$BUILDS/$PREFIX_NAME/build-tail.log" 2>/dev/null || true
echo "build $PREFIX_NAME $COMMIT exit=$status"
exit $status
