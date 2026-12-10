#!/bin/bash
# apt-plan.sh IMAGE LOGS DEBS_DIR: apt's plan for the new packages over the published ones. In a throwaway container of
# IMAGE (the published rig set), the published sparky-stereo-welcome is installed first from the edition's tree, so the
# plan is an upgrade of both packages; then `apt-get -s install DEBS_DIR/*.deb` (plan.txt) and its Inst, Remv and Conf
# lines (inst-remv.txt), and apt-get -s's own exit code (plan-exit.txt). Nothing is committed. The container is named PREFIX-plan-PID, its ID appended to CONTAINER_IDS,
# and removed also when a step fails. Environment: DOCKER_HOST, HTTPS_ONLY_APT, CONTAINER_IDS, PREFIX, REPO; PRE: a
# shell command run before the plan (pre.txt), e.g. removing a package the published image does not carry.
set -euo pipefail
IMG=$1; LOGS=$(mkdir -p "$2" && cd "$2" && pwd); DEBS=$(cd "$3" && pwd)
: "${HTTPS_ONLY_APT:?}" "${CONTAINER_IDS:?}" "${PREFIX:?}" "${REPO:?}"
name=${PREFIX}plan-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$name" --pull=never --ulimit core=1 --cpus 2 --user 0 \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly" \
	--mount "type=bind,src=$LOGS,dst=/logs" --mount "type=bind,src=$REPO,dst=/repo,readonly" \
	--mount "type=bind,src=$DEBS,dst=/debs,readonly" -e "PRE=${PRE:-}" "$IMG" bash -c 'set -e
export DEBIAN_FRONTEND=noninteractive; sh /run/https-only-apt.sh > /dev/null
apt-get -y update > /logs/update.txt 2>&1
apt-get -y --no-install-recommends install sparky-stereo-welcome > /logs/published-welcome.txt 2>&1 || { tail -20 /logs/published-welcome.txt; exit 1; }
[ -z "$PRE" ] || sh -c "$PRE" > /logs/pre.txt 2>&1
dpkg-query -W -f="\${Package}\t\${Version}\n" variety sparky-stereo-welcome sparky-stereo-look plasma-wallpaper-stereo-image > /logs/before.txt 2>&1 || true
rc=0; apt-get -s --no-install-recommends install /debs/*.deb > /logs/plan.txt 2>&1 || rc=$?
echo "$rc" > /logs/plan-exit.txt
grep -E "^(Inst|Remv|Conf|Purg)" /logs/plan.txt > /logs/inst-remv.txt || true' > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
cat "$LOGS/before.txt" "$LOGS/inst-remv.txt"
