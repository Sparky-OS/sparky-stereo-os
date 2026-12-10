#!/bin/bash
# wsdev-run.sh SRC BUILD SCRIPT [ARGS...]: run SCRIPT (a file of rig/, mounted at /lane) in the lane's plasma-workspace
# dev image (WSDEV_IMAGE, default vr677-wsdev:1) as uid 1000, the source tree SRC read-only at /src and the build folder
# BUILD at /build, no network, at most 4 processors, bounded by LIMIT seconds (default 3600). The container is named
# PREFIX-wsdev-PID, its full ID appended to CONTAINER_IDS, and removed at the end also when a step fails.
# Environment: DOCKER_HOST, CONTAINER_IDS, PREFIX, LIMIT, WSDEV_IMAGE, FUNCTIONS (passed to the script).
set -euo pipefail
SRC=$(cd "$1" && pwd); BUILD=$(mkdir -p "$2" && cd "$2" && pwd); SCRIPT=$3; shift 3
: "${CONTAINER_IDS:?}" "${PREFIX:?}"
HERE=$(cd "$(dirname "$0")" && pwd)
# dbus-daemon and Qt look the user up: a passwd and group naming uid 1000 (the image has no such user)
printf 'root:x:0:0:root:/root:/bin/bash\nbuilder:x:1000:1000:builder:/build/home:/bin/bash\nnobody:x:65534:65534:nobody:/nonexistent:/usr/sbin/nologin\n' > "$BUILD/passwd"
printf 'root:x:0:\nbuilder:x:1000:\nnogroup:x:65534:\n' > "$BUILD/group"
name=${PREFIX}wsdev-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$name" --pull=never --ulimit core=1 --network none --cpus 4 --user 1000:1000 \
	--mount "type=bind,src=$SRC,dst=/src,readonly" --mount "type=bind,src=$BUILD,dst=/build" \
	--mount "type=bind,src=$HERE,dst=/lane,readonly" -e HOME=/build/home -e FUNCTIONS="${FUNCTIONS:-}" \
	--mount "type=bind,src=$BUILD/passwd,dst=/etc/passwd,readonly" --mount "type=bind,src=$BUILD/group,dst=/etc/group,readonly" \
	"${WSDEV_IMAGE:-vr677-wsdev:1}" timeout "${LIMIT:-3600}" bash "/lane/$SCRIPT" "$@" > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
