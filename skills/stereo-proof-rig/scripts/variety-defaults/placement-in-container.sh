#!/bin/bash
# placement-in-container.sh IMAGE BUILD RED_SPARKY_OS REPO OUT: placement.sh in a throwaway container of IMAGE (the
# published rig set) after apt-get update through https-only-apt, so make-meta.py's apt-cache reads the container's indexes.
# The container is named PREFIX-placement-PID, its ID appended to CONTAINER_IDS. Environment: DOCKER_HOST, CONTAINER_IDS,
# PREFIX, HTTPS_ONLY_APT.
set -euo pipefail
IMG=$1; BUILD=$(cd "$2" && pwd); RED=$(cd "$3" && pwd); REPO=$(cd "$4" && pwd); OUT=$(mkdir -p "$5" && cd "$5" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
: "${CONTAINER_IDS:?}" "${PREFIX:?}" "${HTTPS_ONLY_APT:?}"
name=${PREFIX}placement-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$name" --pull=never --ulimit core=1 --cpus 4 --user 0 \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly" \
	--mount "type=bind,src=$BUILD,dst=/build,readonly" --mount "type=bind,src=$RED,dst=/red,readonly" \
	--mount "type=bind,src=$REPO,dst=/repo,readonly" --mount "type=bind,src=$HERE/placement.sh,dst=/placement.sh,readonly" \
	--mount "type=bind,src=$OUT,dst=/out" "$IMG" bash -c 'set -e
sh /run/https-only-apt.sh > /out/https-only-apt.log 2>&1
apt-get update > /out/apt-update.log 2>&1
TMPDIR=/tmp bash /placement.sh /build /red /repo /out' > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
