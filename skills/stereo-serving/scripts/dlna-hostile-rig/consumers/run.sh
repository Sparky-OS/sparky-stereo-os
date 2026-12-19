#!/bin/bash
# One run of a program on KPipeWire against a picture that changes every 300 ms, in a container with the NVIDIA card:
#   rdp        KRdp's server with libx264 and a FreeRDP client on Xvfb: 58 s moving, 60 s still, 6 s moving again
#   remake     KRdp's server with NVENC: the run lasts until its log says the encoder was remade, then 8 s more
#   noremake   KRdp's server with NVENC, the picture converted on the processor so the encoder is never remade, 20 s
#   resize     KRdp's server with NVENC: after the remake (none with CONVERSION=processor) the screen is turned and turned
#              back (kscreen-doctor rotation), each turn changing the stream's size, then 8 s more each
#   keeperfail KRdp's server with NVENC asked and FAIL_OPEN given: what is told when the kept session cannot open, 20 s
#   two        KRdp's server with NVENC and two FreeRDP clients, the second connected at the first one's first frame: after
#              both encoders were remade (none with CONVERSION=processor) and 4 s more, the first client leaves; the second
#              stays 20 s more, then leaves too and the server is left idle for 6 s
#   spectacle  Spectacle records the screen for 10 s with libx264
# GDB=1 starts KRdp's server under gdb in the container (a backtrace at a fault, never a core file on the host).
# CONVERSION=processor has KPipeWire convert NVENC's pictures on the processor (KPIPEWIRE_NVENC_CONVERSION).
# FAIL_OPEN=WxH preloads fail-open.c into KRdp's server: the first open of a video encoder at that size fails (256x144
# is the small NVENC session KPipeWire keeps open); with FAIL_OPEN_EVERY=1 every open at that size fails, not only the
# first. ENCODER=auto lets KPipeWire choose the encoder (else it is forced).
# The evidence goes to $RIG_DIR/consumers/NAME: the window (UTC start and end, the load and the card's encoder sessions
# before), the card's reading before and after (card-before, card-after: its encoder sessions and the programs computing
# on it, where nvidia-smi is on the host), the SHA-256 of the scripts and the fake input client that ran
# (scripts.sha256), the driver's output and the session's own files; the container's id goes to $RIG_DIR/.container-ids.
# Usage: IMAGE=dlna-rig-consumers:20 [GDB=1] [CONVERSION=processor] [FAKEINPUT=FILE] [RIG_PREFIX=dlna-rig] RIG_DIR=...
#        RIG_SCRATCH=... DOCKER_HOST=... run.sh NAME rdp|remake|noremake|resize|two|keeperfail|spectacle
set -uo pipefail
: "${DOCKER_HOST:?the Docker socket}"
L=${RIG_DIR:?a folder for the evidence and the container ids}
S=${RIG_SCRATCH:?a folder for the runs and the builds}
NAME=${1:?a run name}
KIND=${2:?a run kind: rdp, remake, noremake, resize, two, keeperfail or spectacle}
HERE=$(cd "$(dirname "$0")" && pwd)
case $KIND in rdp|remake|noremake|resize|two|keeperfail|spectacle) ;; *) echo "FAIL no run kind $KIND: rdp, remake, noremake, resize, two, keeperfail or spectacle"; exit 2 ;; esac
OUT=$L/consumers/$NAME
mkdir -p "$OUT"
FAKEINPUT=${FAKEINPUT:-$S/build2/fakeinput}
if [ ! -x "$FAKEINPUT" ]; then
  echo "FAIL no fake input client at $FAKEINPUT: build it with build.sh tools (README, Running) or name it with FAKEINPUT=FILE" | tee "$OUT/driver"
  exit 2
fi
FAKEINPUT=$(realpath -e "$FAKEINPUT")
find "$HERE" -maxdepth 1 -type f -exec sha256sum {} + | sort -k2 > "$OUT/scripts.sha256"; sha256sum "$FAKEINPUT" >> "$OUT/scripts.sha256"
# the card before and after: its encoder sessions and the programs computing on it (another run there is company)
card() { command -v nvidia-smi > /dev/null || { echo "no nvidia-smi on this host"; return; }
  date -u --iso-8601=seconds
  timeout 20 nvidia-smi --query-gpu=index,name,driver_version,encoder.stats.sessionCount,utilization.gpu,utilization.encoder --format=csv
  timeout 20 nvidia-smi --query-compute-apps=pid,process_name,used_memory --format=csv; }
card > "$OUT/card-before" 2>&1
sessions=$(awk -F', ' 'NR==3{print $4}' "$OUT/card-before")
C=${RIG_PREFIX:-dlna-rig}-consumer-$NAME
echo "$(date -u --iso-8601=seconds) start $KIND, image ${IMAGE:?the consumers image}, load $(cut -d' ' -f1-3 /proc/loadavg), card encoder sessions before: ${sessions:-not read}" > "$OUT/window"
RC=0
timeout 235 docker run --name "$C" --pull=never --ulimit core=1 --cpus 4 --network none --device nvidia.com/gpu=0 --cap-add SYS_NICE \
    -e GDB="${GDB:-}" -e CONVERSION="${CONVERSION:-}" -e FAIL_OPEN="${FAIL_OPEN:-}" -e FAIL_OPEN_EVERY="${FAIL_OPEN_EVERY:-}" -e ENCODER="${ENCODER:-}" \
    -v "$HERE/../fail-open.c:/fail-open.c:ro" -v "$HERE:/test:ro" -v "$FAKEINPUT:/fakeinput:ro" "$IMAGE" timeout 220 bash /test/desktop.sh "$KIND" > "$OUT/driver" 2>&1 || RC=$?
echo "$(date -u --iso-8601=seconds) end, exit $RC" >> "$OUT/window"
card > "$OUT/card-after" 2>&1
docker inspect -f '{{.Id}}' "$C" >> "$L/.container-ids"
docker cp "$C:/out/." "$OUT/" 2> /dev/null
docker rm "$C" > /dev/null
grep -E '^(PASS|FAIL|VERDICT|STILL|remake line|size line)' "$OUT/driver"
exit "$RC"
