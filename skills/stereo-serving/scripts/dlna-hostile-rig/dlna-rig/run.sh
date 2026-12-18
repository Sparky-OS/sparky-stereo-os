#!/bin/bash
# Row 888: one run of the DLNA proof. Continuation 2: two containers, two network namespaces.
#   td888-NAME-tv  the television's side (tv.sh): --network none, NET_ADMIN, --init; gmediarender and fixture.py there
#   td888-NAME     the computer's side (setup.sh, session.sh, scenario.py): --network none, NET_ADMIN, NET_RAW,
#                  SYS_NICE (kwin_wayland's file capability), the NVIDIA card through CDI (KWin's virtual backend draws
#                  with OpenGL only on a render node, and NVENC needs it), --pid container:td888-NAME-tv so setup.sh can
#                  move the veth's other end into the television's namespace (netns 1)
# Nothing routes out of either namespace; no Docker network is made (house rule for discovery tests).
# Every row on the card is bounded by timeout; the UTC window is written to run-times.txt.
# Usage: run.sh NAME red|green|nomark [ENCODER] [NET start|later] [ROWSET]
set -u
L=${RIG_DIR:?a folder for the evidence and the container ids}
RIG_SCRIPTS=${RIG_SCRIPTS:-$(cd "$(dirname "$0")/.." && pwd)}
S=${RIG_SCRATCH:?a folder for the runs and the builds}
export DOCKER_HOST=${DOCKER_HOST:?the Docker socket}
NAME=${1:?name}
ROWS=${2:?red, green or nomark}
ENCODER=${3:-libx264}
NET=${4:-later}
ROWSET=${5:-all}
# RIG_IMAGE (default td888-rig:2) and GDB=1 (the daemon under gdb, which needs td888-rig:3) from the environment
IMAGE=${RIG_IMAGE:-td888-rig:2}
GDB=${GDB:-}
# RIG_GPU (continuation 3): nvidia (default, the RTX 3060 through CDI) or amd (the station's AMD card alone, its render node
# renderD128, for VA-API); a run on the AMD card has no NVIDIA device
GPU=${RIG_GPU:-nvidia}
if [ "$GPU" = amd ]; then
    GPUARGS="--device /dev/dri/renderD128 --group-add $(stat -c %g /dev/dri/renderD128)"
else
    GPUARGS="--device nvidia.com/gpu=0 --group-add 44 --group-add 125"
fi
OUT=$S/runs/$NAME
EV=$L/evidence/$NAME
mkdir -p "$OUT" "$EV"
B=${RIG_BUILD_CLONE:?the clone whose commit the head line names}
case $ROWS in
red) HEAD="daemon: milestone 1 prototype, build clone 800e706ea (build/throw-install, /tools); KPipeWire: kpw-work dd8167e (build/kpw-install)" ;;
green) HEAD="daemon: build clone $(git -C $B rev-parse --short=9 HEAD) as built: $(cat $S/build2/throw-usr-install/BUILT-FROM 2>/dev/null || echo unrecorded) (build2/throw-usr-install, /usr); KPipeWire: kpw-work $(cat $S/build2/kpw-install/BUILT-FROM 2>/dev/null || echo unrecorded) (build2/kpw-install)" ;;
base) HEAD="KPipeWire: the image's 6.7.4-1+stereo3d20 as installed; harness build2/twoenc-build (evidence/c2/builds/twoenc.log)" ;;
kpw21) HEAD="KPipeWire: kpw-work $(git -C $S/kpw-work rev-parse --short=7 HEAD) (build2/kpw-install) over the image's; harness build2/twoenc-build" ;;
red2) HEAD="daemon: round two's, build clone afe2abfa3 (build2/throw-usr-install-afe2abfa3, /usr); KPipeWire: kpw-work 0121a2b (build2/kpw-install-0121a2b)" ;;
swapred) HEAD="daemon: milestone 1 prototype, build clone 800e706ea (build/throw-install, /tools); KPipeWire: kpw-work order888-m1fix $(git -C $S/kpw-work rev-parse --short=7 order888-m1fix 2>/dev/null) = dd8167e with the remake fixed (build2/kpw-install-m1fix)" ;;
nomark) HEAD="daemon: build clone $(git -C $B rev-parse --short=9 HEAD) (build2/throw-usr-install, /usr); KPipeWire: kpw-work $(git -C $S/kpw-work rev-parse --short=7 HEAD) with the mark switched off (build2/kpw-nomark-install, evidence/c2/builds/kpw-nomark.log)" ;;
esac
SCRIPTS=$(cd $RIG_SCRIPTS && sha256sum dlna-rig/*.sh dlna-rig/*.py readback.py eyes.py eyes-client.c fail-open.c twoenc/* hide-registry.c | sha256sum | cut -c1-16)
RIG_HEAD="row 888 rig run $NAME: rows $ROWS, encoder $ENCODER, network $NET, rowset $ROWSET, image $IMAGE, card $GPU, daemon under gdb: ${GDB:-no}; $HEAD; rig scripts sha256 $SCRIPTS (each in rig.txt)"
echo "$RIG_HEAD" > "$OUT/run-head.txt"
echo "start $(date -u --iso-8601=seconds)" > "$OUT/run-times.txt"
timeout 60 docker run -d --name td888-$NAME-tv --pull=never --ulimit core=1 --cpus 2 --init --network none --cap-add NET_ADMIN \
    -v $RIG_SCRIPTS:/scripts:ro -v "$OUT:/out" $IMAGE bash /scripts/dlna-rig/tv.sh /out > "$OUT/tv-container.txt" 2>&1
docker inspect -f '{{.Id}}' td888-$NAME-tv >> $L/.container-ids
echo "gpu row start $(date -u --iso-8601=seconds)" >> "$OUT/run-times.txt"
timeout 1500 docker run --name td888-$NAME --pull=never --ulimit core=1 --cpus 4 --network none --pid container:td888-$NAME-tv \
    --cap-add NET_ADMIN --cap-add NET_RAW --cap-add SYS_NICE \
    $GPUARGS \
    --sysctl net.ipv4.conf.all.rp_filter=0 --sysctl net.ipv4.conf.default.rp_filter=0 \
    -e ROWS=$ROWS -e ENCODER=$ENCODER -e NET=$NET -e ROWSET=$ROWSET -e GDB="$GDB" -e RIG_COMMIT="$RIG_HEAD" \
    -v $RIG_SCRIPTS:/scripts:ro -v ${RIG_RECIPE:?the package source folder}:/recipe:ro \
    -v $S/build:/build:ro -v $S/build2:/build2:ro -v "$OUT:/out" \
    $IMAGE bash /scripts/dlna-rig/setup.sh /out > "$OUT/console.log" 2>&1
RC=$?
echo "gpu row end $(date -u --iso-8601=seconds) exit $RC" >> "$OUT/run-times.txt"
docker inspect -f '{{.Id}}' td888-$NAME >> $L/.container-ids
touch "$OUT/ctl/done" 2> /dev/null
timeout 60 docker wait td888-$NAME-tv > /dev/null 2>&1
docker logs td888-$NAME-tv > "$OUT/tv-console.log" 2>&1
docker rm -f td888-$NAME td888-$NAME-tv > /dev/null 2>&1
echo "end $(date -u --iso-8601=seconds) exit $RC" >> "$OUT/run-times.txt"
# the evidence: what a reader needs, not the captures (they stay in the scratch run folder)
cp "$OUT"/{run-head.txt,run-times.txt,times.txt,session.txt,rig.txt,installed.txt,net.txt,scenario.log,rows.jsonl,throwd.log,kwin.log,console.log} "$EV/" 2> /dev/null
cp -r "$OUT/rows" "$OUT/tv" "$OUT/fixture" "$OUT/twoenc" "$OUT/cast" "$EV/" 2> /dev/null
rm -f "$EV"/cast/*.mkv "$EV"/cast/*.pem "$EV"/rows/*.ts 2> /dev/null
find "$EV/fixture" -name '*.ts' -delete 2> /dev/null
rm -f "$EV"/twoenc/*.mp4 "$EV"/twoenc/remake-*.h264 "$EV"/twoenc/resize-*.h264 2> /dev/null
cp "$OUT/renderer/gmediarender.log" "$EV/" 2> /dev/null
echo "run $NAME exit $RC" >> "$OUT/run-times.txt"
echo DONE >> "$OUT/run-times.txt"
exit $RC
