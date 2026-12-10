#!/bin/bash
# mkadd.sh FROM TAG PACKAGE...: the image FROM with Debian's PACKAGEs added over HTTPS only (HTTPS_ONLY_APT), committed
# as TAG. Container PREFIX-mkadd-PID, its ID appended to CONTAINER_IDS, removed also when a step fails.
# Environment: DOCKER_HOST, HTTPS_ONLY_APT, CONTAINER_IDS, PREFIX; REPO (optional: the edition's tree, read only at /repo,
# for a rig image whose apt sources name it).
set -euo pipefail
FROM=$1; TAG=$2; shift 2
: "${HTTPS_ONLY_APT:?}" "${CONTAINER_IDS:?}" "${PREFIX:?}"
name=${PREFIX}mkadd-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
repo=(); [ -z "${REPO:-}" ] || repo=(--mount "type=bind,src=$REPO,dst=/repo,readonly")
docker create --name "$name" --pull=never --ulimit core=1 --cpus 4 "${repo[@]}" \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" --mount "type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly" \
	"$FROM" bash -c 'set -e; export DEBIAN_FRONTEND=noninteractive; sh /run/https-only-apt.sh
apt-get -y update > /tmp/update.txt 2>&1 || { tail -20 /tmp/update.txt; exit 1; }
apt-get -y -o Acquire::Retries=5 --no-install-recommends install "$@" > /tmp/install.txt 2>&1 || { tail -30 /tmp/install.txt; exit 1; }
dpkg-query -W -f="\${Package}\t\${Version}\n" "$@"
apt-get clean; rm -rf /var/lib/apt/lists/* /tmp/update.txt /tmp/install.txt' mkadd "$@" > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
docker commit "$name" "$TAG" > /dev/null
echo "built $TAG"
