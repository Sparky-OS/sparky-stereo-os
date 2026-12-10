#!/bin/bash
# mklookbuilder.sh TAG REPO: the lane's build image for sparky-stereo-look's build.sh (its SPARKY_BUILD_IMAGE): Debian
# testing pinned by digest (BASE_IMAGE) with what that recipe's container steps run (the Lean Code standalone and its
# gates: dpkg-dev, gcc, nodejs, node-acorn, perl, python3, python3-yaml; git for the source date) and
# sparky-stereo-problems from the published tree REPO (its catalog verb makes the journal catalogues), over HTTPS only.
# Container PREFIX-mklookbuilder-PID, its ID appended to CONTAINER_IDS. Environment: DOCKER_HOST, BASE_IMAGE,
# HTTPS_ONLY_APT, CONTAINER_IDS, PREFIX, LOGS.
set -euo pipefail
TAG=$1; REPO=$(cd "${2:?published tree}" && pwd)
: "${BASE_IMAGE:?}" "${HTTPS_ONLY_APT:?}" "${CONTAINER_IDS:?}" "${PREFIX:?}" "${LOGS:?}"
mkdir -p "$LOGS"
name=${PREFIX}mklookbuilder-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$name" --pull=never --ulimit core=1 --cpus 4 \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" --mount "type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly" --mount "type=bind,src=$LOGS,dst=/logs" \
	--mount "type=bind,src=$REPO,dst=/repo,readonly" \
	"$BASE_IMAGE" bash -c 'set -e; export DEBIAN_FRONTEND=noninteractive; sh /run/https-only-apt.sh
apt-get -y update > /logs/update.txt 2>&1
apt-get -y -o Acquire::Retries=5 --no-install-recommends install ca-certificates build-essential dpkg-dev gcc nodejs node-acorn perl python3 python3-yaml git xz-utils rsync > /logs/install.txt 2>&1 || { tail -30 /logs/install.txt; exit 1; }
install -m 644 /repo/sparky-stereo-repo.asc /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc
printf "Types: deb\nURIs: file:/repo\nSuites: mashtabba\nComponents: main\nSigned-By: /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc\n" > /etc/apt/sources.list.d/sparky-stereo.sources
apt-get -y update > /logs/update-edition.txt 2>&1
apt-get -y --no-install-recommends install sparky-stereo-problems > /logs/install-problems.txt 2>&1 || { tail -30 /logs/install-problems.txt; exit 1; }
rm /etc/apt/sources.list.d/sparky-stereo.sources
dpkg-query -W -f="\${Package}\t\${Version}\n" > /logs/packages.txt
apt-get clean; rm -rf /var/lib/apt/lists/*' > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
docker commit "$name" "$TAG" > /dev/null
echo "built $TAG"
