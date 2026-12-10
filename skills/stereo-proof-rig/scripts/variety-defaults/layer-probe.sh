#!/bin/bash
# layer-probe.sh IMAGE OUT FILE...: what the stereo layer decides for each picture (layer-probe/probe.cpp: Picture::load on a
# stereo and a flat output, and detectAnaglyph), in a throwaway container of IMAGE (a rig image with the edition's stereo
# layer installed) given g++, the Qt and stereo layer development files from the image's own sources (the edition's tree
# at /repo, read only), no graphics card. OUT gets probe.txt and install.txt. The container is named PREFIX-layerprobe-PID,
# its full ID appended to CONTAINER_IDS, and removed also when a step fails. Environment: DOCKER_HOST, HTTPS_ONLY_APT,
# CONTAINER_IDS, PREFIX, REPO.
set -euo pipefail
IMG=$1; OUT=$(mkdir -p "$2" && cd "$2" && pwd); shift 2
: "${HTTPS_ONLY_APT:?}" "${CONTAINER_IDS:?}" "${PREFIX:?}" "${REPO:?}"
HERE=$(cd "$(dirname "$0")" && pwd)
name=${PREFIX}layerprobe-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
files=(); mounts=()
for f in "$@"; do b=$(basename "$f"); mounts+=(--mount "type=bind,src=$(cd "$(dirname "$f")" && pwd)/$b,dst=/pictures/$b,readonly"); files+=("/pictures/$b"); done
docker create --name "$name" --pull=never --ulimit core=1 --cpus 4 --user 0 \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly" \
	--mount "type=bind,src=$REPO,dst=/repo,readonly" --mount "type=bind,src=$HERE/layer-probe/probe.cpp,dst=/probe/probe.cpp,readonly" \
	--mount "type=bind,src=$OUT,dst=/out" "${mounts[@]}" "$IMG" bash -c 'set -e
export DEBIAN_FRONTEND=noninteractive; sh /run/https-only-apt.sh > /dev/null
apt-get -y update > /out/update.txt 2>&1
apt-get -y --no-install-recommends install g++ pkgconf qt6-base-dev libstereo-layer-dev > /out/install.txt 2>&1 || { tail -20 /out/install.txt; exit 1; }
dpkg-query -W -f="\${Package}\t\${Version}\n" libstereo-layer1 libstereo-layer-dev qt6-base-dev libqt6gui6 >> /out/install.txt
g++ -std=c++20 -fPIC -O1 /probe/probe.cpp -o /tmp/probe -I/usr/include/stereo-layer $(pkg-config --cflags --libs Qt6Gui Qt6Core) -lstereo-layer
/tmp/probe "$@" > /out/probe.txt' probe "${files[@]}" > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
cat "$OUT/probe.txt"
