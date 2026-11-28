#!/bin/bash
# apt-plan-online.sh DEBS OUT: apt's plan (LC_ALL=C) for the two successors on a bare Debian testing with the published round
# r1127a as a file: source, deb-multimedia and the edition's pins from r1127a's sparky-stereo-apt; the staged packages are a
# flat local source. Plans: drivesync alone, and kaccounts-providers alone (an upgrade of Debian's package), read on Inst
# and Remv lines.
# Env: DOCKER_HOST, REPO, CONF, HTTPS_ONLY_APT, BASE_IMAGE, CONTAINER_IDS.
set -euo pipefail
DEBS=$(cd "${1:?}" && pwd); OUT=$(mkdir -p "${2:?}" && cd "$2" && pwd)
: "${REPO:?}" "${CONF:?}" "${HTTPS_ONLY_APT:?}" "${BASE_IMAGE:?}" "${CONTAINER_IDS:?}"
name=${PREFIX:-standin}-aptplan-$$
docker create --name "$name" --ulimit core=1 --platform linux/amd64 --cpus 2 --user 0 --add-host repo.sparkyos.org:127.0.0.1 --add-host d2server:127.0.0.1 \
	--mount type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=$REPO,dst=/repo,readonly" --mount "type=bind,src=$CONF,dst=/aptconf,readonly" \
	--mount "type=bind,src=$DEBS,dst=/debs,readonly" --mount "type=bind,src=$OUT,dst=/out" "$BASE_IMAGE" bash -c "
set -e; export DEBIAN_FRONTEND=noninteractive LC_ALL=C; sh /run/https-only-apt.sh >/dev/null
apt-get -y update >/dev/null 2>&1; apt-get -y --no-install-recommends install ca-certificates dpkg-dev >/dev/null 2>&1
install -m 644 /repo/sparky-stereo-repo.asc /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc
printf 'Types: deb\nURIs: file:/repo\nSuites: mashtabba\nComponents: main\nSigned-By: /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc\n' > /etc/apt/sources.list.d/sparky-stereo-local.sources
apt-get -y update >/dev/null 2>&1; apt-get -y --no-install-recommends install deb-multimedia-keyring >/dev/null 2>&1
cp /aptconf/sparky-stereo /aptconf/sparky-stereo-only-ours /etc/apt/preferences.d/; cp /aptconf/sparky-stereo-deb-multimedia.sources /etc/apt/sources.list.d/
sh /run/https-only-apt.sh >/dev/null
mkdir -p /local && cp /debs/*.deb /local/ && (cd /local && dpkg-scanpackages . > Packages 2>/dev/null)
echo 'deb [trusted=yes] file:/local ./' > /etc/apt/sources.list.d/local.list
apt-get -y update > /out/update.txt 2>&1
apt-cache policy drivesync kaccounts-providers > /out/policy.txt
apt-get -s install drivesync > /out/plan-drivesync.txt 2>&1
apt-get -y --no-install-recommends install kaccounts-providers=4:26.08.2-1 > /out/install-debian-provider.txt 2>&1
apt-get -s install kaccounts-providers > /out/plan-provider-upgrade.txt 2>&1
for f in plan-drivesync plan-provider-upgrade; do echo \"\$f: Inst \$(grep -c '^Inst' /out/\$f.txt) Remv \$(grep -c '^Remv' /out/\$f.txt)\"; done | tee /out/summary.txt
chown -R $(id -u):$(id -g) /out"
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
status=0; docker start -a "$name" || status=$?
docker rm -f "$name" >/dev/null
exit "$status"
