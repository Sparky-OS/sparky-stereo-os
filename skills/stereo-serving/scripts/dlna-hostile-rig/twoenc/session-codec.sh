#!/bin/bash
# Row 888, continuation 10: a refusal is the codec's. In the rig's session (session.sh, ROWSET=codec, the NVIDIA card) one process
# makes two streams, the second 5 s after the first, with KPipeWire's own order of encoders. The small NVENC session KPipeWire
# opens before a codec's first stream is made to fail for one codec alone (fail-open.c, FAIL_OPEN_CODEC).
#   hevcfails  HEVC first, hevc_nvenc's small session refused: the H.264 stream is made by h264_nvenc
#   h264fails  H.264 first, h264_nvenc's small session refused: the HEVC stream is made by hevc_nvenc
#   again      HEVC twice, hevc_nvenc's small session refused: tried once, said once, and hevc_nvenc makes neither
#   midway     one H.264 stream made by h264_nvenc whose filter fails once 6 s in: KPipeWire goes on with libx264, and the
#              program is told the encoder that is in use from then on
#   nexttime   on an empty compile cache a program ends 2 s into its stream, while the card's conversion is being prepared, and its
#              helper is gone with it; the next program prepares the conversion again and has it
# Usage: session-codec.sh OUT_DIR
set -u
OUT=${1:?out}
D=$OUT/twoenc
mkdir -p "$D"
/build2/eyes-client --output Virtual-0 > "$D/eyes-client.log" 2>&1 &
EYES=$!
sleep 3
FAILED=0 RAN=0
one() { # one CASE FIRST-CODEC SECOND-CODEC FAILING-ENCODER EXPECTED-SECOND-ENCODER (not:NAME, any but that one)
    local c=$1 first=$2 second=$3 fails=$4 want=$5
    echo "$c start $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
    touch "$D/$c.open"
    TWOENC_SECOND=$second LD_PRELOAD=/build2/fail-open.so FAIL_OPEN_MARKER="$D/$c.open" FAIL_OPEN_EVERY=1 FAIL_OPEN_SIZE=256x144 FAIL_OPEN_CODEC=$fails \
        QT_LOGGING_RULES='kpipewire_record_logging.debug=true' QT_MESSAGE_PATTERN='%{time yyyy-MM-ddThh:mm:ss.zzz}Z %{message}' \
        timeout -k 5 45 /build2/twoenc-build/twoenc encoded "$D/$c.out" 12 "$first" > "$D/$c.log" 2>&1
    local rc=$? opened tried said v=PASS
    echo "$c exit $rc $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
    opened=$(sed -n 's/^told the second stream: encoderOpened //p' "$D/$c.log" | sort -u | paste -sd' ')
    tried=$(grep -c "on purpose" "$D/$c.log")
    said=$(grep -c 'is not used until this program is started again' "$D/$c.log")
    case $want in not:*) [ "$opened" != "${want#not:}" ] || v=FAIL ;; *) [ "$opened" = "$want" ] || v=FAIL ;; esac
    [ "$tried" = 1 ] && [ "$said" = 1 ] && [ $rc = 0 ] || v=FAIL
    [ $v = PASS ] || FAILED=$((FAILED + 1))
    RAN=$((RAN + 1))
    echo "$v $c: $fails refused; the second stream ($second) made by [${opened:-none}], expected [$want]; tried $tried time(s), said $said time(s); exit $rc" >> "$D/verdict.txt"
}
one hevcfails HEVCMain H264Main hevc_nvenc h264_nvenc
one h264fails H264Main HEVCMain h264_nvenc hevc_nvenc
one again HEVCMain HEVCMain hevc_nvenc not:hevc_nvenc
c=midway
echo "$c start $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
( sleep 6; touch "$D/$c.filter" ) &
LD_PRELOAD=/build2/fail-open.so FAIL_FILTER_MARKER="$D/$c.filter" KPIPEWIRE_NVENC_CONVERSION=processor QT_LOGGING_RULES='kpipewire_record_logging.debug=true' \
    QT_MESSAGE_PATTERN='%{time yyyy-MM-ddThh:mm:ss.zzz}Z %{message}' timeout -k 5 45 /build2/twoenc-build/twoenc encoded "$D/$c.out" 12 H264Main > "$D/$c.log" 2>&1
rc=$?
echo "$c exit $rc $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
opened=$(sed -n 's/^told: encoderOpened //p' "$D/$c.log" | paste -sd' ')
v=PASS; [ "$opened" = "h264_nvenc libx264" ] && [ $rc = 0 ] && grep -q 'on purpose' "$D/$c.log" || { v=FAIL; FAILED=$((FAILED + 1)); }
RAN=$((RAN + 1))
echo "$v $c: the program was told of the encoders [$opened], expected [h264_nvenc libx264]; exit $rc" >> "$D/verdict.txt"
# the helper's processes still there; a comm holds the first 15 letters of a name
helpers() { cat /proc/[0-9]*/comm 2> /dev/null | grep -c '^kpipewire-prepa'; }
c=nexttime
export CUDA_CACHE_PATH=$D/cache
for part in cut whole; do
    seconds=2; [ $part = whole ] && seconds=25
    echo "$c-$part start $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
    KPIPEWIRE_FORCE_ENCODER=h264_nvenc QT_LOGGING_RULES='kpipewire_record_logging.debug=true' QT_MESSAGE_PATTERN='%{time yyyy-MM-ddThh:mm:ss.zzz}Z %{message}' \
        timeout -k 5 60 /build2/twoenc-build/twoenc encoded "$D/$c.out" $seconds H264Main > "$D/$c-$part.log" 2>&1
    rc=$?
    declare "rc_$part=$rc"
    echo "$c-$part exit $rc $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
    sleep 1
    declare "left_$part=$(helpers)"
done
v=PASS
grep -q 'is being prepared' "$D/$c-cut.log" && ! grep -q 'conversion for NVENC is ready' "$D/$c-cut.log" && [ "$rc_cut $left_cut $rc_whole $left_whole" = "0 0 0 0" ] \
    && grep -q 'conversion for NVENC is ready' "$D/$c-whole.log" || { v=FAIL; FAILED=$((FAILED + 1)); }
RAN=$((RAN + 1))
echo "$v $c: the first program ended while the conversion was prepared (exit $rc_cut, helpers left $left_cut); the next one: [$(sed -n 's/.*\(is ready: .*\)/\1/p' "$D/$c-whole.log" | head -1)], exit $rc_whole, helpers left $left_whole" >> "$D/verdict.txt"
kill $EYES 2> /dev/null
echo "VERDICT: $([ $FAILED = 0 ] && echo PASS || echo FAIL) ($((RAN - FAILED)) of $RAN cases as expected)" >> "$D/verdict.txt"
cat "$D/verdict.txt"
[ $FAILED = 0 ]
