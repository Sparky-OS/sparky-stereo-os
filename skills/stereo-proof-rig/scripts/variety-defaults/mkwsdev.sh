#!/bin/bash
# mkwsdev.sh TAG REPO ARCHIVE: the lane's image for compiling and testing plasma-workspace's shell (continuation 3): Debian
# testing pinned by digest (BASE_IMAGE), over HTTPS only (HTTPS_ONLY_APT), with the published edition tree REPO pinned
# first as the recipe's build job pins it (build-job-anticheat-restart.sh) and deb-multimedia (its keyring from ARCHIVE),
# then the build dependencies of the published plasma-workspace 4:6.7.4-2+stereo3d14+lc1 source and ninja. Container
# PREFIX-mkwsdev-PID, its ID appended to CONTAINER_IDS, removed also when a step fails. Environment: DOCKER_HOST,
# BASE_IMAGE, HTTPS_ONLY_APT, CONTAINER_IDS, PREFIX, LOGS.
set -euo pipefail
TAG=$1; REPO=$(cd "${2:?published tree}" && pwd); ARCHIVE=$(cd "${3:?archive folder}" && pwd)
: "${BASE_IMAGE:?}" "${HTTPS_ONLY_APT:?}" "${CONTAINER_IDS:?}" "${PREFIX:?}" "${LOGS:?}"
mkdir -p "$LOGS"
name=${PREFIX}mkwsdev-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$name" --pull=never --ulimit core=1 --cpus 4 \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" --mount "type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly" --mount "type=bind,src=$LOGS,dst=/logs" \
	--mount "type=bind,src=$REPO,dst=/repo,readonly" --mount "type=bind,src=$ARCHIVE,dst=/archive,readonly" \
	"$BASE_IMAGE" bash -c 'set -e; export DEBIAN_FRONTEND=noninteractive; sh /run/https-only-apt.sh
apt-get -y update > /logs/update.txt 2>&1
apt-get -y -o Acquire::Retries=5 --no-install-recommends install ca-certificates build-essential dpkg-dev devscripts ninja-build xauth > /logs/install.txt 2>&1 || { tail -30 /logs/install.txt; exit 1; }
install -m 644 /repo/sparky-stereo-repo.asc /usr/share/keyrings/sparky-stereo-repo.asc
install -m 644 /archive/deb-multimedia-keyring.gpg /usr/share/keyrings/deb-multimedia-keyring.gpg
printf "Types: deb\nURIs: file:/repo\nSuites: mashtabba\nComponents: main\nSigned-By: /usr/share/keyrings/sparky-stereo-repo.asc\n" > /etc/apt/sources.list.d/sparky.sources
printf "Types: deb\nURIs: https://www.deb-multimedia.org\nSuites: forky\nComponents: main non-free\nSigned-By: /usr/share/keyrings/deb-multimedia-keyring.gpg\n" > /etc/apt/sources.list.d/multimedia.sources
printf "Package: *\nPin: release o=Sparky Stereo OS\nPin-Priority: 1001\n" > /etc/apt/preferences.d/edition
apt-get --error-on=any update > /logs/update-edition.txt 2>&1
apt-get -y -o Acquire::Retries=5 --allow-downgrades --no-install-recommends build-dep /repo/pool/main/p/plasma-workspace/plasma-workspace_6.7.4-2+stereo3d14+lc1.dsc > /logs/build-dep.txt 2>&1 || { tail -40 /logs/build-dep.txt; exit 1; }
rm /etc/apt/sources.list.d/sparky.sources /etc/apt/sources.list.d/multimedia.sources
dpkg-query -W -f="\${Package}\t\${Version}\n" > /logs/packages.txt
apt-get clean; rm -rf /var/lib/apt/lists/*' > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
docker commit "$name" "$TAG" > /dev/null
echo "built $TAG"
