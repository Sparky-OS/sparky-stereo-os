#!/bin/bash
# SPDX-License-Identifier: MIT
# build-probe.sh RIG_IMAGE REPO_DIR OUT: media-probe built against the rig image's own KDE Frameworks, in a throwaway
# container of that image (the development packages never enter the rig image). OUT/media-probe runs in the rig.
set -euo pipefail
IMG=${1:?rig image}; REPO=$(cd "${2:?repo tree}" && pwd); OUT=${3:?out}; mkdir -p "$OUT"
HERE=$(cd "$(dirname "$0")" && pwd)
: "${HTTPS_ONLY_APT:?the https-only apt helper}"
NAME=${NAME_PREFIX:-media-rig}-probe-$$
rm -f "$OUT/cid"
docker run --rm --cidfile "$OUT/cid" --name "$NAME" --pull=never --ulimit core=1 --platform linux/amd64 --cpus 4 --add-host repo.sparkyos.org:127.0.0.1 \
	--mount type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=$REPO,dst=/repo,readonly" --mount "type=bind,src=$HERE/probe,dst=/src,readonly" \
	--mount "type=bind,src=$(cd "$OUT" && pwd),dst=/out" "$IMG" bash -c '
set -e; export DEBIAN_FRONTEND=noninteractive
sh /run/https-only-apt.sh > /dev/null; rm -f /etc/apt/sources.list.d/sparky-stereo.sources
apt-get update > /out/update.txt 2>&1
apt-get -y --no-install-recommends install cmake g++ make extra-cmake-modules qt6-base-dev libkf6kio-dev libkf6filemetadata-dev libkf6service-dev libkf6coreaddons-dev > /out/install.txt 2>&1 || { tail -30 /out/install.txt; exit 1; }
cmake -S /src -B /tmp/b -DCMAKE_BUILD_TYPE=Release > /out/cmake.txt 2>&1 && cmake --build /tmp/b -j4 > /out/build.txt 2>&1 || { tail -n 30 /out/cmake.txt /out/build.txt; exit 1; }
install -m755 /tmp/b/media-probe /out/media-probe
dpkg-query -W -f "\${Package}\t\${Version}\n" libkf6kiocore6 libkf6filemetadata3 libqt6core6t64 > /out/built-against.tsv 2>/dev/null || true
chown -R 1000:1000 /out'
cat "$OUT/cid" >> "${CONTAINER_IDS:-/dev/null}"; echo >> "${CONTAINER_IDS:-/dev/null}"
