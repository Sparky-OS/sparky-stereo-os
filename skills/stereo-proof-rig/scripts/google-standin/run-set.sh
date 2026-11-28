#!/bin/bash
# run-set.sh SET OUTROOT: the row 299 continuation's cases, one fresh container and login each.
#   red    the build without the Online Accounts patch (PREFIX-rig:red): one sign-in then DriveSync and KIO GDrive; two accounts; no account
#   green  the build with it and the provider successor (PREFIX-rig:green): the same, plus refresh, a refused grant, removal
set -u
SET=$1; OUT=$2
HERE=$(cd "$(dirname "$0")" && pwd)
# Env: DOCKER_HOST, CONTAINER_IDS, SKILL_SCRIPTS (stereo-proof-rig/scripts), RED_DIR, RENDER_GROUP, PREFIX (image names
#      PREFIX-rig:red and PREFIX-rig:green, made with mkcase.sh)
: "${CONTAINER_IDS:?}" "${SKILL_SCRIPTS:?}" "${RED_DIR:?}" "${RENDER_GROUP:?}"
export CPUS=${CPUS:-4} CASE_TIMEOUT=${CASE_TIMEOUT:-1200}
started=$(date --iso-8601=seconds)
mkdir -p "$OUT"
# each case with the machine's load (1, 5 and 15 minutes, all processors) and the time before and after it, in OUT/loads.txt
runcase() {
	echo "$(basename "$1") start $(date -u +%T) load $(cut -d' ' -f1-3 /proc/loadavg) of $(nproc) processors" >> "$OUT/loads.txt"
	bash "$HERE/run-case.sh" "$IMG" "$@"
	echo "$(basename "$1") end $(date -u +%T) load $(cut -d' ' -f1-3 /proc/loadavg)" >> "$OUT/loads.txt"
}
IMG=${PREFIX:-standin}-rig:$SET
common=(BIN=/usr/bin/drivesync SECRETS=kwallet OAUTH_ENV=0)
if [ "$SET" = red ]; then
	runcase "$OUT/$SET-online" "${common[@]}" SCENARIO=scenario-online.sh "PHASES=oa ds kio"
else
	runcase "$OUT/$SET-online" "${common[@]}" SCENARIO=scenario-online.sh TOKEN_TTL=75
fi
runcase "$OUT/$SET-two" "${common[@]}" SCENARIO=scenario-choose.sh OA_ACCOUNTS=2
runcase "$OUT/$SET-none" "${common[@]}" SCENARIO=scenario-choose.sh OA_ACCOUNTS=0
for c in "$OUT"/"$SET"-*/; do echo "== $c"; cut -c22- "$c/marks.txt"; done
coredumpctl list -q --since "$started" 2>&1 | head -3
