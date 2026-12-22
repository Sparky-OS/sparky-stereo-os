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
#              stays 20 s more, then leaves too and the server is left idle for 6 s. LEAVE_AT=S has the first client leave S
#              seconds after the server's first accepted frame instead
#   term       KRdp's server with NVENC and a client connected, stopped as its unit is stopped: SIGTERM, then up to
#              STOP_WAIT seconds (default 90, systemd's own default stop time) for it to end. TERM_AT=S stops it S seconds
#              after its first accepted frame, while KPipeWire still prepares the card's conversion
#   spectacle  Spectacle records the screen for 10 s (RECORD_S=S for another length) with libx264 (ENCODER names another)
#   close      Spectacle is closed while it records with NVENC: CLOSE=quit (default) asks it to quit over D-Bus, as a
#              session's end or its window does; CLOSE=term sends SIGTERM; then up to STOP_WAIT seconds for it to end
#   midway     KRdp's server for a headset's panel, KPipeWire's own order of encoders: NVENC's video filter fails once (fail-open.c),
#              KPipeWire goes on with the next encoder, and KRdp's journal must name it
#   gone       the screen KRdp's server streams is turned off (a second screen stays): the compositor ends the stream; what the
#              server says and does in 15 s
#   gonerec    the same under Spectacle's recording: is the recording ended and its file whole with no stop from the person
# Every kind reads the exit status of the program under test: 0 is its normal end (the close kind's SIGTERM: 143 too).
# GDB=1 starts KRdp's server (or the close kind's Spectacle, CLOSE=quit) under gdb in the container (a backtrace at a fault, never a core file on the host).
# CONVERSION=processor has KPipeWire convert NVENC's pictures on the processor (KPIPEWIRE_NVENC_CONVERSION).
# FAIL_OPEN=WxH preloads fail-open.c into KRdp's server: the first open of a video encoder at that size fails (256x144
# is the small NVENC session KPipeWire keeps open); with FAIL_OPEN_EVERY=1 every open at that size fails, not only the
# first. ENCODER=auto lets KPipeWire choose the encoder (else it is forced: the kind's own, or the one ENCODER names).
# CARD=none hides the NVIDIA card: the container gets RENDER_NODE alone (another maker's render node, which KWin needs to
# draw), and VA-API is refused to the program, so KPipeWire's order reaches NVENC on a machine without NVIDIA's card.
# HOLD=all opens NVENC sessions until the driver refuses another and keeps them during the run; HOLD=leave-one then closes
# the newest, so one is free.
# PANEL=1 gives KRdp a headset's panel (a descriptor file) instead of the first screen: its journal then names the encoder.
# The evidence goes to $RIG_DIR/consumers/NAME: the window (UTC start and end, the load and the card's encoder sessions
# before), the card's reading before and after (card-before, card-after: its encoder sessions and the programs computing
# on it, where nvidia-smi is on the host), the SHA-256 of the scripts and the fake input client that ran
# (scripts.sha256), the driver's output and the session's own files; the container's id goes to $RIG_DIR/.container-ids.
# Usage: IMAGE=dlna-rig-consumers:20 [GDB=1] [CONVERSION=processor] [FAKEINPUT=FILE] [RIG_PREFIX=dlna-rig] RIG_DIR=...
#        RIG_SCRATCH=... DOCKER_HOST=... run.sh NAME rdp|remake|noremake|resize|two|keeperfail|term|midway|gone|spectacle|close|gonerec
set -uo pipefail
: "${DOCKER_HOST:?the Docker socket}"
L=${RIG_DIR:?a folder for the evidence and the container ids}
S=${RIG_SCRATCH:?a folder for the runs and the builds}
NAME=${1:?a run name}
KIND=${2:?a run kind: rdp, remake, noremake, resize, two, keeperfail, term, midway, gone, spectacle, close or gonerec}
HERE=$(cd "$(dirname "$0")" && pwd)
case $KIND in rdp|remake|noremake|resize|two|keeperfail|term|midway|gone|spectacle|close|gonerec) ;; *) echo "FAIL no run kind $KIND: rdp, remake, noremake, resize, two, keeperfail, term, midway, gone, spectacle, close or gonerec"; exit 2 ;; esac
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
# the container's first process is Docker's init (it reaps, and passes signals on), and every bound ends in a SIGKILL: a
# program that hangs in its exit does not end at SIGTERM, and a client killed alone leaves its container running
case ${CARD:-nvidia} in
none) NODE=${RENDER_NODE:?CARD=none needs RENDER_NODE, the render node of a card that is not NVIDIA}
      grep -qi 0x10de "/sys/class/drm/$(basename "$NODE")/device/vendor" && { echo "FAIL $NODE is an NVIDIA card" | tee "$OUT/driver"; exit 2; }
      CARDARGS=(--device "$NODE") ;;
nvidia) CARDARGS=(--device nvidia.com/gpu=0) ;;
*) echo "FAIL no card $CARD: nvidia or none" | tee "$OUT/driver"; exit 2 ;;
esac
timeout -k 10 ${RUN_WAIT:-235} docker run --name "$C" --init --pull=never --ulimit core=1 --cpus 4 --network none "${CARDARGS[@]}" --cap-add SYS_NICE \
    -e LEAVE_AT="${LEAVE_AT:-}" -e STOP_WAIT="${STOP_WAIT:-}" -e RECORD_S="${RECORD_S:-}" -e TERM_AT="${TERM_AT:-}" -e END_WITHIN="${END_WITHIN:-}" -e CLOSE="${CLOSE:-}" -e CARD="${CARD:-}" -e HOLD="${HOLD:-}" -e PANEL="${PANEL:-}" \
    -e GDB="${GDB:-}" -e CONVERSION="${CONVERSION:-}" -e FAIL_OPEN="${FAIL_OPEN:-}" -e FAIL_OPEN_EVERY="${FAIL_OPEN_EVERY:-}" -e ENCODER="${ENCODER:-}" \
    -v "$HERE/../fail-open.c:/fail-open.c:ro" -v "$HERE:/test:ro" -v "$FAKEINPUT:/fakeinput:ro" "$IMAGE" timeout -k 5 220 bash /test/desktop.sh "$KIND" > "$OUT/driver" 2>&1 || RC=$?
echo "$(date -u --iso-8601=seconds) end, exit $RC" >> "$OUT/window"
card > "$OUT/card-after" 2>&1
docker inspect -f '{{.Id}}' "$C" >> "$L/.container-ids"
docker cp "$C:/out/." "$OUT/" 2> /dev/null
docker rm -f "$C" > /dev/null
grep -E '^(PASS|FAIL|VERDICT|STILL|remake line|size line|TIMES|told:|encoder)' "$OUT/driver"
exit "$RC"
