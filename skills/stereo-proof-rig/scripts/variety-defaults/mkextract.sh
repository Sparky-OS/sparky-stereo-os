#!/bin/bash
# mkextract.sh FROM TAG PACKAGE...: the image FROM with the files of Debian's PACKAGEs unpacked over / (dpkg-deb -x, no
# maintainer scripts, dependencies not installed), downloaded over HTTPS only (HTTPS_ONLY_APT), committed as TAG. For a
# test that needs a package's data (plasma-nano's shell package for plasma-workspace's shelltest) whose dependencies
# would install the very package under test. Container PREFIX-mkextract-PID, its ID appended to CONTAINER_IDS, removed
# also when a step fails. Environment: DOCKER_HOST, HTTPS_ONLY_APT, CONTAINER_IDS, PREFIX.
set -euo pipefail
FROM=$1; TAG=$2; shift 2
: "${HTTPS_ONLY_APT:?}" "${CONTAINER_IDS:?}" "${PREFIX:?}"
name=${PREFIX}mkextract-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$name" --pull=never --ulimit core=1 --cpus 4 \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" --mount "type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly" \
	"$FROM" bash -c 'set -e; export DEBIAN_FRONTEND=noninteractive; sh /run/https-only-apt.sh
apt-get -y update > /tmp/update.txt 2>&1 || { tail -20 /tmp/update.txt; exit 1; }
mkdir -p /tmp/debs; cd /tmp/debs
apt-get -y -o Acquire::Retries=5 download "$@" > /tmp/download.txt 2>&1 || { tail -20 /tmp/download.txt; exit 1; }
for deb in /tmp/debs/*.deb; do dpkg-deb -f "$deb" Package Version | paste -sd " "; sha256sum "$deb" | cut -c1-64; dpkg-deb -x "$deb" /; done
apt-get clean; rm -rf /var/lib/apt/lists/* /tmp/debs /tmp/update.txt /tmp/download.txt' mkextract "$@" > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
docker commit "$name" "$TAG" > /dev/null
echo "built $TAG"
