#!/bin/bash
# One run of a program on KPipeWire against a picture that changes every 300 ms, in a container with the NVIDIA card:
#   rdp        KRdp's server with libx264 and a FreeRDP client on Xvfb: 58 s moving, 60 s still, 6 s moving again
#   remake     KRdp's server with NVENC: the run lasts until its log says the encoder was remade, then 8 s more
#   spectacle  Spectacle records the screen for 10 s with libx264
# GDB=1 starts KRdp's server under gdb in the container (a backtrace at a fault, never a core file on the host).
# The evidence goes to $RIG_DIR/consumers/NAME: the window (UTC start and end, the load before), the driver's output and
# the session's own files; the container's id goes to $RIG_DIR/.container-ids.
# Usage: IMAGE=dlna-rig-consumers:20 [GDB=1] [FAKEINPUT=FILE] [RIG_PREFIX=dlna-rig] RIG_DIR=... RIG_SCRATCH=... DOCKER_HOST=...
#        run.sh NAME rdp|remake|spectacle
set -uo pipefail
: "${DOCKER_HOST:?the Docker socket}"
L=${RIG_DIR:?a folder for the evidence and the container ids}
S=${RIG_SCRATCH:?a folder for the runs and the builds}
NAME=${1:?a run name}
KIND=${2:?rdp, remake or spectacle}
HERE=$(cd "$(dirname "$0")" && pwd)
FAKEINPUT=$(realpath -e "${FAKEINPUT:-$S/build2/fakeinput}")
OUT=$L/consumers/$NAME
mkdir -p "$OUT"
C=${RIG_PREFIX:-dlna-rig}-consumer-$NAME
echo "$(date -u --iso-8601=seconds) start $KIND, image ${IMAGE:?the consumers image}, load $(cut -d' ' -f1-3 /proc/loadavg)" > "$OUT/window"
RC=0
timeout 235 docker run --name "$C" --pull=never --ulimit core=1 --cpus 4 --network none --device nvidia.com/gpu=0 --cap-add SYS_NICE \
    -e GDB="${GDB:-}" -v "$HERE:/test:ro" -v "$FAKEINPUT:/fakeinput:ro" "$IMAGE" timeout 220 bash /test/desktop.sh "$KIND" > "$OUT/driver" 2>&1 || RC=$?
echo "$(date -u --iso-8601=seconds) end, exit $RC" >> "$OUT/window"
docker inspect -f '{{.Id}}' "$C" >> "$L/.container-ids"
docker cp "$C:/out/." "$OUT/" 2> /dev/null
docker rm "$C" > /dev/null
grep -E '^(PASS|FAIL|VERDICT|STILL|remake line)' "$OUT/driver"
exit "$RC"
