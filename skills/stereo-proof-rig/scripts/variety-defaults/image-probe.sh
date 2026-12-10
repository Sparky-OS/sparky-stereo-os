#!/bin/bash
# image-probe.sh BUILD OUT: what the published image installs, by the build tree's own resolver-only model of rootfs.sh
# (iso-build/size-probe.sh: apt-setup.sh with the published repository online, simulate-image.py), in a container of the
# Debian testing image the lane's other images come from, with python3-apt; OUT gets the probe's files and dpkg-l.txt
# (its status as `ii NAME VERSION` lines, the form check-programs-placed.py --image reads). The container is named
# PREFIX-probe-PID, its ID appended to CONTAINER_IDS, then removed. Environment: DOCKER_HOST, CONTAINER_IDS, PREFIX,
# HTTPS_ONLY_APT, BASE_IMAGE; LISTS: another lists folder (default BUILD/sparky-os/lists). The edition's apt pins and
# repository files are mounted where rootfs.sh and apt-setup.sh read them (/edition-apt, /edition-repo), as build-beta.sh does.
set -euo pipefail
BUILD=$(cd "$1" && pwd); OUT=$(mkdir -p "$2" && cd "$2" && pwd)
: "${CONTAINER_IDS:?}" "${PREFIX:?}" "${HTTPS_ONLY_APT:?}" "${BASE_IMAGE:?}"
name=${PREFIX}probe-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$name" --pull=never --ulimit core=1 --cpus 4 \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly" \
	--mount "type=bind,src=$BUILD/sparky-os/iso-build,dst=/build,readonly" \
	--mount "type=bind,src=${LISTS:-$BUILD/sparky-os/lists},dst=/edition-lists,readonly" \
	--mount "type=bind,src=$BUILD/sparky-os/apt,dst=/edition-apt,readonly" \
	--mount "type=bind,src=$BUILD/sparky-os/repo,dst=/edition-repo,readonly" \
	--mount "type=bind,src=$OUT,dst=/out" "$BASE_IMAGE" bash -c '
set -euo pipefail
sh /run/https-only-apt.sh > /out/https-only-apt.log 2>&1
apt-get update -qq > /out/apt-update.log 2>&1
DEBIAN_FRONTEND=noninteractive apt-get -y -qq install --no-install-recommends python3 python3-apt curl ca-certificates gnupg dpkg-dev > /out/tools.log 2>&1
cp /var/lib/dpkg/status /out/minbase.status
OUT=/out/probe STATUS=/out/minbase.status sh /build/size-probe.sh > /out/probe.log 2>&1
python3 -c "
import sys
for p in open(\"/out/probe/status\").read().split(\"\n\n\"):
    f = dict(l.split(\": \", 1) for l in p.splitlines() if \": \" in l and not l.startswith(\" \"))
    if f.get(\"Package\") and f.get(\"Status\", \"\").endswith(\"installed\"):
        print(\"ii  %s %s %s\" % (f[\"Package\"], f.get(\"Version\", \"\"), f.get(\"Architecture\", \"\")))
" > /out/dpkg-l.txt
' > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
status=0; docker start -a "$name" > "$OUT/container.log" 2>&1 || status=$?
echo "$status" > "$OUT/exit.txt"; echo "probe exit $status"; exit "$status"
