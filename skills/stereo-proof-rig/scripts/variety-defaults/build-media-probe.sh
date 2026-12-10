#!/bin/bash
# build-media-probe.sh RIG_IMAGE OUT: skill stereo-proof-rig's media-probe (scripts/media-types/probe) built against the rig
# image's own KDE Frameworks in a throwaway container of that image, its development packages from the image's own
# sources (the edition's tree at /repo, read only, and Debian's), so the edition's pins hold; OUT/media-probe runs in the
# rig. The skill's own build-probe.sh drops the edition's source, which leaves this rig's Qt without development files.
# Container PREFIX-mediaprobe-PID, its ID appended to CONTAINER_IDS, removed also when a step fails.
# Environment: DOCKER_HOST, HTTPS_ONLY_APT, CONTAINER_IDS, PREFIX, REPO, SKILLS (the skills clone).
set -euo pipefail
IMG=$1; OUT=$(mkdir -p "$2" && cd "$2" && pwd)
: "${HTTPS_ONLY_APT:?}" "${CONTAINER_IDS:?}" "${PREFIX:?}" "${REPO:?}" "${SKILLS:?}"
name=${PREFIX}mediaprobe-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$name" --pull=never --ulimit core=1 --cpus 4 --user 0 \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly" \
	--mount "type=bind,src=$REPO,dst=/repo,readonly" \
	--mount "type=bind,src=$SKILLS/skills/stereo-proof-rig/scripts/media-types/probe,dst=/src,readonly" \
	--mount "type=bind,src=$OUT,dst=/out" "$IMG" bash -c 'set -e
export DEBIAN_FRONTEND=noninteractive; sh /run/https-only-apt.sh > /dev/null
apt-get -y update > /out/update.txt 2>&1
apt-get -y --no-install-recommends install cmake g++ make extra-cmake-modules qt6-base-dev libkf6kio-dev libkf6filemetadata-dev libkf6service-dev libkf6coreaddons-dev > /out/install.txt 2>&1 || { tail -30 /out/install.txt; exit 1; }
cmake -S /src -B /tmp/b -DCMAKE_BUILD_TYPE=Release > /out/cmake.txt 2>&1 && cmake --build /tmp/b -j4 > /out/build.txt 2>&1 || { tail -n 30 /out/cmake.txt /out/build.txt; exit 1; }
install -m755 /tmp/b/media-probe /out/media-probe
dpkg-query -W -f "\${Package}\t\${Version}\n" libkf6kiocore6 libkf6service6 libqt6core6t64 > /out/built-against.tsv 2>/dev/null || true
chown -R 1000:1000 /out' > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
