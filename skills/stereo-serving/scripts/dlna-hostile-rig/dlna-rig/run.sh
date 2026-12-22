#!/bin/bash
# Row 888: one run of the DLNA proof. Continuation 2: two containers, two network namespaces.
#   PREFIX-NAME-tv  the television's side (tv.sh): --network none, NET_ADMIN, --init; gmediarender and fixture.py there
#   PREFIX-NAME     the computer's side (setup.sh, session.sh, scenario.py): --network none, NET_ADMIN, NET_RAW,
#                  SYS_NICE (kwin_wayland's file capability), the NVIDIA card through CDI (KWin's virtual backend draws
#                  with OpenGL only on a render node, and NVENC needs it), --pid container:PREFIX-NAME-tv so setup.sh can
#                  move the veth's other end into the television's namespace (netns 1)
# Nothing routes out of either namespace; no Docker network is made (house rule for discovery tests).
# Every row on the card is bounded by timeout; the UTC window is written to run-times.txt.
# Usage: run.sh NAME red|green|nomark [ENCODER] [NET start|later] [ROWSET]
set -u
L=${RIG_DIR:?a folder for the evidence and the container ids}
RIG_SCRIPTS=${RIG_SCRIPTS:-$(cd "$(dirname "$0")/.." && pwd)}
P=${RIG_PREFIX:-dlna-rig}
S=${RIG_SCRATCH:?a folder for the runs and the builds}
: "${RIG_RECIPE:?the package source folder}"
export DOCKER_HOST=${DOCKER_HOST:?the Docker socket}
NAME=${1:?name}
ROWS=${2:?red, green or nomark}
ENCODER=${3:-libx264}
NET=${4:-later}
ROWSET=${5:-all}
# RIG_IMAGE (default dlna-rig:1, rig-image.sh makes it) and GDB=1 (the daemon under gdb: add gdb to the image) from the environment
# CONVERSION=processor: the daemon's KPipeWire converts NVENC's pictures on the processor (KPIPEWIRE_NVENC_CONVERSION), so
# its first NVENC encoder is never remade and a size change rebuilds the process's first NVENC session (rows F5 and F6)
IMAGE=${RIG_IMAGE:-dlna-rig:1}
GDB=${GDB:-}
CONVERSION=${CONVERSION:-}
# ENCODER auto: KPipeWire chooses the encoder by its own order. SMALL_FAILS=1: every open of a 256x144 video encoder fails on
# purpose (KPipeWire's small NVENC session), so NVENC is refused and the next encoder of the order makes the picture
# (ROWSET encoder). ROWSET encoder ends with its Throw running: session.sh then stops the daemon with SIGTERM during it.
# The computer's container joins the television's PID namespace, whose first process is Docker's init: no --init of its own.
# RIG_GPU: nvidia (default, the NVIDIA card through Docker's CDI) or amd (an AMD card's render node alone, RIG_RENDER_NODE,
# default /dev/dri/renderD128, for VA-API); the groups of the host's card and render nodes are given to the container, as
# the host names them
GPU=${RIG_GPU:-nvidia}
if [ "$GPU" = amd ]; then
    NODE=${RIG_RENDER_NODE:-/dev/dri/renderD128}
    GPUARGS="--device $NODE --group-add $(stat -c %g "$NODE")"
else
    GPUARGS="--device nvidia.com/gpu=0 $(for d in /dev/dri/card* /dev/dri/renderD*; do stat -c '--group-add %g' "$d"; done | sort -u | tr '\n' ' ')"
fi
# ROWSET german: the image has no locale but C; setup.sh makes de_DE.UTF-8 from the host's locale sources
[ "$ROWSET" = german ] && GPUARGS="$GPUARGS -v ${RIG_I18N:-/usr/share/i18n}:/usr/share/i18n:ro"
OUT=$S/runs/$NAME
EV=$L/evidence/$NAME
mkdir -p "$OUT" "$EV"
B=${RIG_BUILD_CLONE:?the clone whose commit the head line names}
case $ROWS in
green) HEAD="daemon: build clone $(git -C $B rev-parse --short=9 HEAD) as built: $(cat $S/build2/throw-usr-install/BUILT-FROM 2>/dev/null || echo unrecorded) (build2/throw-usr-install, /usr); KPipeWire: $(cat $S/build2/kpw-install/BUILT-FROM 2>/dev/null || echo unrecorded) (build2/kpw-install)" ;;
installed) HEAD="the packages installed in the image $IMAGE, nothing laid over them (their versions and checksums in installed.txt)" ;;
base) HEAD="KPipeWire: the image's as installed; harness build2/twoenc-build" ;;
kpw21) HEAD="KPipeWire: $(cat $S/build2/kpw-install/BUILT-FROM 2>/dev/null || echo unrecorded) (build2/kpw-install) over the image's; harness build2/twoenc-build" ;;
nomark) HEAD="daemon: $(cat $S/build2/throw-usr-install/BUILT-FROM 2>/dev/null || echo unrecorded) (build2/throw-usr-install, /usr); KPipeWire: $(cat $S/build2/kpw-install/BUILT-FROM 2>/dev/null || echo unrecorded) with the mark switched off (build2/kpw-nomark-install)" ;;
*) HEAD="a red: daemon $(cat $S/build2/throw-usr-install-$ROWS/BUILT-FROM 2>/dev/null || echo unrecorded) (build2/throw-usr-install-$ROWS, /usr); KPipeWire: $(cat $S/build2/kpw-install-$ROWS/BUILT-FROM 2>/dev/null || echo unrecorded) (build2/kpw-install-$ROWS)" ;;
esac
SCRIPTS=$(cd $RIG_SCRIPTS && sha256sum dlna-rig/*.sh dlna-rig/*.py dlna-rig/*.c readback.py eyes.py eyes-client.c fail-open.c twoenc/* hide-registry.c page/* | sha256sum | cut -c1-16)
SCENARIO=$(sha256sum $RIG_SCRIPTS/dlna-rig/scenario.py | cut -d' ' -f1)
RIG_HEAD="row 888 rig run $NAME: rows $ROWS, encoder $ENCODER,${CONVERSION:+ conversion $CONVERSION,} network $NET, rowset $ROWSET, image $IMAGE, card $GPU, daemon under gdb: ${GDB:-no}; $HEAD; rig scripts sha256 $SCRIPTS (each in rig.txt); scenario.py sha256 $SCENARIO"
echo "$RIG_HEAD" > "$OUT/run-head.txt"
echo "start $(date -u --iso-8601=seconds)" > "$OUT/run-times.txt"
# the page's rows show a few sets, so its list fits one screen (fixture.py FIXTURE_KEYS)
FIXTURE_KEYS=
case $ROWSET in page | nosearch | recovery | noanswer | encoder | midencoder) FIXTURE_KEYS=pausing,chosen-mode,chosen-codec,two-profiles,cast-model,renderer-eu,sink-mpeg2 ;;
words | newlogin) FIXTURE_KEYS=named,renderer-eu ;; german) FIXTURE_KEYS=chosen-codec ;; esac
timeout -k 5 60 docker run -d --name $P-$NAME-tv --pull=never --ulimit core=1 --cpus 2 --init --network none --cap-add NET_ADMIN -e FIXTURE_KEYS=$FIXTURE_KEYS \
    -v $RIG_SCRIPTS:/scripts:ro -v "$OUT:/out" $IMAGE bash /scripts/dlna-rig/tv.sh /out > "$OUT/tv-container.txt" 2>&1
docker inspect -f '{{.Id}}' $P-$NAME-tv >> $L/.container-ids
echo "gpu row start $(date -u --iso-8601=seconds)" >> "$OUT/run-times.txt"
timeout -k 10 1500 docker run --name $P-$NAME --pull=never --ulimit core=1 --cpus 4 --network none --pid container:$P-$NAME-tv \
    --cap-add NET_ADMIN --cap-add NET_RAW --cap-add SYS_NICE \
    $GPUARGS \
    --sysctl net.ipv4.conf.all.rp_filter=0 --sysctl net.ipv4.conf.default.rp_filter=0 \
    -e ROWS=$ROWS -e ENCODER=$ENCODER -e NET=$NET -e ROWSET=$ROWSET -e GDB="$GDB" -e CONVERSION="$CONVERSION" -e SMALL_FAILS="${SMALL_FAILS:-}" -e HEVC="${HEVC:-}" -e RIG_COMMIT="$RIG_HEAD" \
    -v $RIG_SCRIPTS:/scripts:ro -v "$RIG_RECIPE:/recipe:ro" \
    -v $S/build2:/build2:ro -v "$OUT:/out" \
    $IMAGE bash /scripts/dlna-rig/setup.sh /out > "$OUT/console.log" 2>&1
RC=$?
echo "gpu row end $(date -u --iso-8601=seconds) exit $RC" >> "$OUT/run-times.txt"
docker inspect -f '{{.Id}}' $P-$NAME >> $L/.container-ids
touch "$OUT/ctl/done" 2> /dev/null
timeout -k 5 60 docker wait $P-$NAME-tv > /dev/null 2>&1
docker logs $P-$NAME-tv > "$OUT/tv-console.log" 2>&1
docker rm -f $P-$NAME $P-$NAME-tv > /dev/null 2>&1
echo "end $(date -u --iso-8601=seconds) exit $RC" >> "$OUT/run-times.txt"
# the evidence: what a reader needs, not the captures (they stay in the scratch run folder)
cp "$OUT"/*.cpu.stat "$EV/"
cp "$OUT"/{run-head.txt,run-times.txt,times.txt,session.txt,rig.txt,installed.txt,net.txt,scenario.log,rows.jsonl,throwd.log,kwin.log,console.log} "$EV/" 2> /dev/null
cp -r "$OUT/rows" "$OUT/tv" "$OUT/fixture" "$OUT/twoenc" "$OUT/cast" "$EV/" 2> /dev/null
rm -f "$EV"/cast/*.mkv "$EV"/cast/*.pem "$EV"/rows/*.ts 2> /dev/null
find "$EV/rows" -name 'received.ts' -size +5M -delete 2> /dev/null
find "$EV/fixture" -name '*.ts' -delete 2> /dev/null
rm -f "$EV"/twoenc/*.mp4 "$EV"/twoenc/remake-*.h264 "$EV"/twoenc/resize-*.h264 2> /dev/null
cp "$OUT/renderer/gmediarender.log" "$EV/" 2> /dev/null
echo "run $NAME exit $RC" >> "$OUT/run-times.txt"
echo DONE >> "$OUT/run-times.txt"
exit $RC
