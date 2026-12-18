#!/bin/bash
# Row 888, continuation 2: the NVENC remake inside a live stream, alone. In the rig's session (session.sh,
# ROWSET=remake), the harness's encoded stream (KRdp's consumer) is run six times, one process each: the first for
# 40 s on an empty compile cache, as the daemon's first Throw meets it (the card's conversion is ready 10 to 25 s after
# the first open), the next five for 14 s each with the cache filled (ready within the first second). Each process
# whose encoder was remade inside its live stream ("remaking the encoder") either ends by itself (exit 0) or dies
# (exit 128 + signal). Two of three Throw daemons that met that remake died in runs g5-nvenc and g6-nvenc.
# Usage: session-remake.sh OUT_DIR
set -u
OUT=${1:?out}
D=$OUT/twoenc
mkdir -p "$D"
/build2/eyes-client --output Virtual-0 > "$D/eyes-client.log" 2>&1 &
EYES=$!
sleep 3
REMADE=0
LIVED=0
for i in 1 2 3 4 5 6; do
    secs=14
    [ $i = 1 ] && secs=40
    echo "remake-$i start $(date -u +%Y-%m-%dT%H:%M:%S.%NZ) seconds $secs" >> "$D/times.txt"
    KPIPEWIRE_FORCE_ENCODER=${ENCODER:-h264_nvenc} QT_LOGGING_RULES='kpipewire_record_logging.debug=true' \
        timeout 90 /build2/twoenc-build/twoenc encoded "$D/remake-$i.h264" $secs H264Main > "$D/remake-$i.log" 2>&1
    rc=$?
    echo "remake-$i exit $rc $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
    at=$(grep -m1 "remaking the encoder" "$D/remake-$i.log" | cut -c1-24)
    if [ -n "$at" ]; then
        REMADE=$((REMADE + 1))
        if [ $rc = 0 ]; then
            LIVED=$((LIVED + 1))
            echo "CHECK remake-$i: the encoder was remade inside the live stream at $at; the process ended by itself (exit 0): lived" >> "$D/verdict.txt"
        else
            echo "CHECK remake-$i: the encoder was remade inside the live stream at $at; the process ended with exit $rc: died" >> "$D/verdict.txt"
        fi
    else
        echo "CHECK remake-$i: no remake inside the live stream (exit $rc); not counted" >> "$D/verdict.txt"
    fi
done
kill $EYES 2> /dev/null
sha256sum "$D"/*.h264 > "$D/sha256.txt" 2>&1
if [ $REMADE -gt 0 ] && [ $LIVED = $REMADE ]; then
    echo "VERDICT: PASS ($LIVED of $REMADE processes that remade their NVENC encoder inside the live stream lived)" >> "$D/verdict.txt"
else
    echo "VERDICT: FAIL ($LIVED of $REMADE processes that remade their NVENC encoder inside the live stream lived)" >> "$D/verdict.txt"
fi
cat "$D/verdict.txt"
exit 0
