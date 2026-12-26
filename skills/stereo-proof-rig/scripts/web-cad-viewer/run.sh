#!/bin/bash
# run.sh ROW OUTDIR STEPS [VAR=VALUE ...]: one fresh login of the rig (login-splash/login.sh) with a web viewer row
# (probe.sh, drive.py) in a container of its own, on an internal Docker network whose only way out is the allow-list
# proxy (proxy.sh). KWin and the session's programs on the AMD render node. The container is bounded by timeout
# (CASE_TIMEOUT, at most 290 s); its full ID goes to LANE/.container-ids before it is removed, and the row's UTC start and
# end to LANE/evidence/rows-utc.txt with the host's load average at both (the kernel log is read by someone else
# over those windows).
# Environment: DOCKER_HOST, LANE (the folder of the run), IMAGE (the rig image), NET (the internal network), PREFIX (names),
# DEMO_DIR (a folder of local pages, mounted at /demo), EXTRA_MOUNTS ("SRC:DST ..." read only: a development build of the
# browser, run with BROWSER=DST/its-binary), RENDER_GROUP.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
LANE=${LANE:?the lane folder}; IMAGE=${IMAGE:?the rig image}; NET=${NET:?the internal network}; PREFIX=${PREFIX:-webcad}
ROW=$1; OUT=$2; STEPS=$3; shift 3
mkdir "$OUT"; OUT=$(cd "$OUT" && pwd)
cp "$STEPS" "$OUT/steps.txt"
NODE=/dev/dri/renderD128; GROUP=${RENDER_GROUP:-$(stat -c %g "$NODE")}
envs=(-e CASE=/case -e STEPS=/case/steps.txt -e DESKTOP_PROBE=/webcad/probe.sh -e "PROXY_HOST=$PREFIX-proxy"); for kv in "$@"; do envs+=(-e "$kv"); done
demo=(); [ -n "${DEMO_DIR:-}" ] && demo=(--mount "type=bind,src=$DEMO_DIR,dst=/demo,readonly")
for m in ${EXTRA_MOUNTS:-}; do demo+=(--mount "type=bind,src=${m%%:*},dst=${m#*:},readonly"); done
NAME=$PREFIX-row-$$
T=${CASE_TIMEOUT:-280}; [ "$T" -le 290 ] || T=290
docker create --pull=never --name "$NAME" --ulimit core=1 --network "$NET" --cap-add SYS_NICE --cpus 4 \
	--device "$NODE" --group-add "$GROUP" --user "$(id -u):$(id -g)" --shm-size 1g \
	--mount "type=bind,src=$HERE/..,dst=/rig-scripts,readonly" --mount "type=bind,src=$HERE,dst=/webcad,readonly" "${demo[@]}" \
	--mount "type=bind,src=$OUT,dst=/case" "${envs[@]}" "$IMAGE" timeout "$T" bash /rig-scripts/login-splash/login.sh > /dev/null
docker inspect -f '{{.Id}}' "$NAME" >> "$LANE/.container-ids"
start=$(date -u +%FT%TZ); load0=$(cut -d' ' -f1-3 /proc/loadavg)
st=0; docker start -a "$NAME" > "$OUT/container.log" 2>&1 || st=$?
end=$(date -u +%FT%TZ)
echo "$ROW $start $end exit=$st container=$NAME load $load0 to $(cut -d' ' -f1-3 /proc/loadavg)" >> "$LANE/evidence/rows-utc.txt"
docker rm "$NAME" > /dev/null
rm -rf "$OUT/home" "$OUT/profile"
echo "$ROW exit=$st $start $end"
