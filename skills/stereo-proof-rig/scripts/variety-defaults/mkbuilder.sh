#!/bin/bash
# mkbuilder.sh TAG: the lane's build image for catalogue-rebuilds/build.sh: Debian testing pinned by digest
# (BASE_IMAGE) with build-essential, devscripts and python3, over HTTPS only (HTTPS_ONLY_APT: the build tree's
# tools/https-only-apt.sh). Its container is named PREFIX-mkbuilder-PID, its ID appended to CONTAINER_IDS, and removed
# also when a step fails. Environment: DOCKER_HOST, BASE_IMAGE, HTTPS_ONLY_APT, CONTAINER_IDS, PREFIX, LOGS.
set -euo pipefail
TAG=$1
: "${BASE_IMAGE:?}" "${HTTPS_ONLY_APT:?}" "${CONTAINER_IDS:?}" "${PREFIX:?}" "${LOGS:?}"
mkdir -p "$LOGS"
name=${PREFIX}mkbuilder-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$name" --pull=never --ulimit core=1 --cpus 4 \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" --mount "type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly" --mount "type=bind,src=$LOGS,dst=/logs" \
	"$BASE_IMAGE" bash -c 'set -e; export DEBIAN_FRONTEND=noninteractive; sh /run/https-only-apt.sh
apt-get -y update > /logs/update.txt 2>&1
apt-get -y -o Acquire::Retries=5 --no-install-recommends install ca-certificates build-essential devscripts fakeroot python3 > /logs/install.txt 2>&1 || { tail -30 /logs/install.txt; exit 1; }
dpkg-query -W -f="\${Package}\t\${Version}\n" > /logs/packages.txt
apt-get clean; rm -rf /var/lib/apt/lists/*' > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
docker commit "$name" "$TAG" > /dev/null
echo "built $TAG"
