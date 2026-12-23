#!/bin/bash
# Row 888, continuation 3, finding 6: a resize of the source inside a live NVENC stream. KPipeWire's reconfigureStream()
# (upstream b33eaf22, Nick Haghiri) makes the new encoder before the old one is freed, the order r888-0002 changed in
# remakeEncoder(). The virtual output offers one mode only (round three's first try, kept as outputs.json), so the size
# is asked of the compositor as KRdp asks it when its client's window is resized: the harness calls setRequestedSize()
# (TWOENC_RESIZE_AT, TWOENC_RESIZE_TO; upstream 2706ba68). In the rig's session (session.sh, ROWSET=resize) the harness's
# encoded stream runs three times, one process each, with no constant rate (as KRdp): the first for 40 s on an empty
# compile cache, resized 4 s in (before the card's conversion settles and the encoder is remade), the next two for 24 s,
# resized 10 s in (after their remake). Each event's time is kept, so a death is put on the event just before it.
# Usage: session-resize.sh OUT_DIR
set -u
OUT=${1:?out}
D=$OUT/twoenc
mkdir -p "$D"
kscreen-doctor -j > "$D/outputs.json" 2> "$D/outputs.err"
/build2/eyes-client --output Virtual-0 > "$D/eyes-client.log" 2>&1 &
EYES=$!
sleep 3
RESIZED=0
LIVED=0
for i in 1 2 3; do
    secs=24; at=10; to=960x540
    [ $i = 1 ] && secs=40 && at=4
    [ $i = 2 ] && to=1920x1080
    echo "resize-$i start $(date -u +%Y-%m-%dT%H:%M:%S.%NZ) seconds $secs, size $to asked at $at s" >> "$D/times.txt"
    TWOENC_CONSTANT=0 TWOENC_RESIZE_AT=$at TWOENC_RESIZE_TO=$to \
        KPIPEWIRE_FORCE_ENCODER=${ENCODER:-h264_nvenc} QT_LOGGING_RULES='kpipewire_record_logging.debug=true' \
        QT_MESSAGE_PATTERN='%{time yyyy-MM-ddThh:mm:ss.zzz}Z %{message}' \
        timeout 90 /build2/twoenc-build/twoenc encoded "$D/resize-$i.h264" $secs H264Main > "$D/resize-$i.log" 2>&1
    rc=$?
    echo "resize-$i exit $rc $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
    changed=$(grep -m1 "Source size changed" "$D/resize-$i.log" | cut -c1-160)
    remade=$(grep -m1 "remaking the encoder" "$D/resize-$i.log" | cut -c1-24)
    last=$(grep -E "Source size changed|remaking the encoder" "$D/resize-$i.log" | tail -1 | grep -q "Source size changed" && echo resize || echo remake)
    if [ -n "$changed" ]; then
        RESIZED=$((RESIZED + 1))
        if [ $rc = 0 ]; then
            LIVED=$((LIVED + 1))
            echo "CHECK resize-$i: resized inside the live stream ($changed); remade at ${remade:-never}; ended by itself (exit 0): lived" >> "$D/verdict.txt"
        else
            echo "CHECK resize-$i: resized inside the live stream ($changed); remade at ${remade:-never}; ended with exit $rc, the last event before it: the $last: died" >> "$D/verdict.txt"
        fi
    else
        echo "CHECK resize-$i: no size change reached the encoder (exit $rc; remade at ${remade:-never}); not counted" >> "$D/verdict.txt"
    fi
done
kill $EYES 2> /dev/null
if [ $RESIZED -gt 0 ] && [ $LIVED = $RESIZED ]; then
    echo "VERDICT: PASS ($LIVED of $RESIZED processes that were resized inside a live NVENC stream lived)" >> "$D/verdict.txt"
elif [ $RESIZED = 0 ]; then
    echo "VERDICT: NOT RUN (no size change reached an encoder)" >> "$D/verdict.txt"
else
    echo "VERDICT: FAIL ($LIVED of $RESIZED processes that were resized inside a live NVENC stream lived)" >> "$D/verdict.txt"
fi
cat "$D/verdict.txt"
exit 0
