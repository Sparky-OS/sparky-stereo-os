#!/bin/bash
# mkderived.sh FROM TAG LOGS [DEBS_DIR]: FROM plus the AT-SPI tools a row needs to press a button (at-spi2-core,
# gir1.2-atspi-2.0), then, with DEBS_DIR, the .deb files in it installed by apt: apt's plan (-s) and its log are kept in
# LOGS (plan.txt, install.txt, versions.txt). The container is named PREFIX-derived-PID, its ID appended to CONTAINER_IDS,
# and removed also when a step fails. Environment: DOCKER_HOST, HTTPS_ONLY_APT, CONTAINER_IDS, PREFIX, REPO (the edition's
# tree, read only at /repo, as the image's apt sources name it).
set -euo pipefail
FROM=$1; TAG=$2; LOGS=$(mkdir -p "$3" && cd "$3" && pwd); DEBS=${4:-}
: "${HTTPS_ONLY_APT:?}" "${CONTAINER_IDS:?}" "${PREFIX:?}" "${REPO:?the edition tree the image s apt reads at /repo}"
name=${PREFIX}derived-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
mounts=(--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly"
	--mount "type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly" --mount "type=bind,src=$LOGS,dst=/logs" --mount "type=bind,src=$REPO,dst=/repo,readonly")
[ -z "$DEBS" ] || mounts+=(--mount "type=bind,src=$(cd "$DEBS" && pwd),dst=/debs,readonly")
docker create --name "$name" --pull=never --ulimit core=1 --cpus 4 --user 0 "${mounts[@]}" "$FROM" bash -c 'set -e
export DEBIAN_FRONTEND=noninteractive; sh /run/https-only-apt.sh > /dev/null
apt-get -y update > /logs/update.txt 2>&1
apt-get -y --no-install-recommends install at-spi2-core gir1.2-atspi-2.0 > /logs/atspi.txt 2>&1 || { tail -20 /logs/atspi.txt; exit 1; }
if [ -d /debs ]; then
	apt-get -s --no-install-recommends install /debs/*.deb > /logs/plan.txt 2>&1
	apt-get -y --no-install-recommends install /debs/*.deb > /logs/install.txt 2>&1 || { tail -20 /logs/install.txt; exit 1; }
fi
dpkg-query -W -f="\${Package}\t\${Version}\n" > /logs/versions.txt
apt-get clean; rm -rf /var/lib/apt/lists/*' > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
docker commit "$name" "$TAG" > /dev/null
echo "built $TAG"
