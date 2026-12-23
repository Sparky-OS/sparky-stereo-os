#!/bin/bash
# Row 888, continuation 9: a stream that ends on its own tells its program why. In the rig's session (session.sh, ROWSET=told)
# the harness's encoded stream runs once per case, each with one fault made on purpose (fail-open.c), and what the program was
# told is read from its own lines ("told: errorFound ..."). Cases:
#   restart   libx264, another target bitrate set at 8 s, the encoder opened for it refused (restartEncoder)
#   filter    libx264, the video filter graph fails twice once the stream runs: the first failure goes on in software, the second
#             ends the stream (recoverFilter)
#   recover   libx264, the filter graph fails once and every encoder opened to go on is refused (recoverFilter)
#   packing   hevc_vaapi, side by side frame packing set at 8 s, the encoder opened for it refused: only with
#             RIG_GPU=amd (HEVC=1 in the session, set where a VA-API HEVC encoder opens)
#   control   libx264, another target bitrate at 8 s with no fault: nothing is told, the stream goes on to its end
# Expected of each fault: told exactly once, with that sentence, and the process ends by itself (exit 0).
# Usage: session-told.sh OUT_DIR
set -u
OUT=${1:?out}
D=$OUT/twoenc
mkdir -p "$D"
/build2/eyes-client --output Virtual-0 > "$D/eyes-client.log" 2>&1 &
EYES=$!
sleep 3
FAILED=0 RAN=0
one() { # one CASE ENCODER CODEC EXPECTED-SENTENCE [VAR=VALUE...]
    local c=$1 enc=$2 codec=$3 want=$4; shift 4
    echo "$c start $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
    # the fault is armed 1 s after the stream's own first open, as the program was told of it, however loaded the machine is (a
    # fixed time after the start once met that first open itself)
    ( for i in $(seq 1 60); do grep -q '^told: encoderOpened' "$D/$c.log" 2> /dev/null && break; sleep .1; done; sleep 1; case $c in restart|packing) touch "$D/open-marker" ;; filter) touch "$D/filter-marker" ;; recover) touch "$D/filter-marker" "$D/open-marker" ;; esac ) &
    env "$@" LD_PRELOAD=/build2/fail-open.so FAIL_OPEN_MARKER="$D/open-marker" FAIL_FILTER_MARKER="$D/filter-marker" \
        KPIPEWIRE_FORCE_ENCODER=$enc QT_LOGGING_RULES='kpipewire_record_logging.debug=true' \
        QT_MESSAGE_PATTERN='%{time yyyy-MM-ddThh:mm:ss.zzz}Z %{message}' \
        timeout -k 5 60 /build2/twoenc-build/twoenc encoded "$D/$c.out" 12 "$codec" > "$D/$c.log" 2>&1
    local rc=$? told n
    wait $! 2> /dev/null
    rm -f "$D/open-marker" "$D/filter-marker"
    echo "$c exit $rc $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
    told=$(grep '^told: errorFound' "$D/$c.log" | sed 's/^told: errorFound //' | paste -sd'|')
    n=$(grep -c '^told: errorFound' "$D/$c.log")
    local opened faults
    opened=$(sed -n 's/^told: encoderOpened //p' "$D/$c.log" | paste -sd' ')
    faults=$(grep -c 'on purpose' "$D/$c.log")
    RAN=$((RAN + 1))
    if [ "$told" = "$want" ] && [ $rc = 0 ] && { [ "$c" = control ] || [ "$faults" -gt 0 ]; }; then v=PASS; else v=FAIL; FAILED=$((FAILED + 1)); fi
    echo "$v $c: told [$told] $n time(s), expected [$want]; encoders opened: $opened; faults made: $faults; exit $rc" >> "$D/verdict.txt"
}
if [ -n "${HEVC:-}" ]; then
    one packing hevc_vaapi HEVCMain "Could not restart the video encoder" TWOENC_PACKING_AT=8
else
    one control libx264 H264Main "" TWOENC_BITRATE_AT=8
    one restart libx264 H264Main "Could not restart the video encoder" TWOENC_BITRATE_AT=8
    one filter libx264 H264Main "The video filter failed" FAIL_FILTER_TIMES=2
    one recover libx264 H264Main "Could not recover the video encoder" FAIL_OPEN_EVERY=1
fi
kill $EYES 2> /dev/null
echo "VERDICT: $([ $FAILED = 0 ] && echo PASS || echo FAIL) ($((RAN - FAILED)) of $RAN cases as expected)" >> "$D/verdict.txt"
cat "$D/verdict.txt"
[ $FAILED = 0 ]
