#!/bin/bash
# Row 888, continuation 10: every end of a stream is told once, and only an end is told as one. In the rig's session
# (session.sh, ROWSET=gone) the harness's stream runs once per case, each with one fault made on purpose (fail-open.c,
# empty-buffers.c, or the compositor's stream ended), and what the program was told is read from its own lines
# ("told: errorFound ..."). Cases:
#   gone       the compositor ends its stream 4 s in: told once, and the stream ends by itself, not by its stop at 12 s
#   gonerec    the same under a recording (PipeWireRecord, as Spectacle records): and its file can be read
#   recstop    the same, and the program stops its recorder the moment it is told: the file keeps every frame (as many as in
#              gonerec, within 5), those the encoder still holds included
#   nonode     a stream of a node that is not there: told once, the stream ends by itself
#   nocreate   a stream that cannot be created (no PipeWire to connect to), destroyed 3 s in: told once, destroyed at once
#   saturated  the encoder never gives a packet (told, not an end), then the encoder opened for another bitrate is refused at
#              8 s, which ends the stream: the end is told too
#   satstop    the encoder never gives a packet and the program stops at 12 s: the stream ends
#   unreadable the stream's buffers carry no memory for 3 s, twice: told once
#   stopfault  the video filter fails at the program's own stop: nothing is told
#   appgone    the application ends 6 s in and the recording is destroyed after it, as a child of the application (Spectacle's
#              recorder): the program ends and the file can be read
# A case passes when what was told, how it ended and its exit are the expected ones. Every case has fault files of its own.
# Usage: session-gone.sh OUT_DIR
set -u
OUT=${1:?out}
D=$OUT/twoenc
mkdir -p "$D"
/build2/eyes-client --output Virtual-0 > "$D/eyes-client.log" 2>&1 &
EYES=$!
sleep 3
FAILED=0 RAN=0
GONE="The compositor's stream has ended"
NOOUT="Encoder produced no output; the filter queue saturated"
one() { # one CASE MODE itself|stop|destroyed EXPECTED-TOLD [VAR=VALUE...]
    local c=$1 mode=$2 how=$3 want=$4; shift 4
    echo "$c start $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
    local out=$D/$c.out; [ "$mode" = record ] && out=$D/$c.mp4
    case $c in saturated | satstop) touch "$D/$c.stall" ;; esac
    ( case $c in
      saturated) sleep 7; touch "$D/$c.open" ;;
      stopfault) sleep 11; touch "$D/$c.stall" ;;
      unreadable) for at in 1 2; do sleep 3; touch "$D/$c.empty"; sleep 3; mv "$D/$c.empty" "$D/$c.empty-done-$at"; done ;; esac ) &
    local fault=$!
    env "$@" LD_PRELOAD=/build2/fail-open.so:/build2/empty-buffers.so FAIL_OPEN_MARKER="$D/$c.open" FAIL_FILTER_MARKER="$D/$c.filter" \
        FAIL_STALL_MARKER="$D/$c.stall" EMPTY_BUFFERS_MARKER="$D/$c.empty" \
        KPIPEWIRE_FORCE_ENCODER=libx264 QT_LOGGING_RULES='kpipewire_record_logging.debug=true;kpipewire_logging.debug=true' \
        QT_MESSAGE_PATTERN='%{time yyyy-MM-ddThh:mm:ss.zzz}Z %{message}' \
        timeout -k 5 45 /build2/twoenc-build/twoenc "$mode" "$out" 12 > "$D/$c.log" 2>&1
    local rc=$? told ended v
    wait $fault 2> /dev/null
    echo "$c exit $rc $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
    told=$(sed -n 's/^told: errorFound //p' "$D/$c.log" | sed 's/ (PipeWire data type.*//' | paste -sd'|')
    if [ $rc = 124 ] || [ $rc = 137 ]; then ended="never (killed after 45 s)"
    elif grep -q '^destroyed in' "$D/$c.log"; then ended=destroyed
    elif grep -q '^the application ends' "$D/$c.log"; then ended=application
    elif grep -q '^no end within' "$D/$c.log"; then ended="never (its own 42 s)"
    elif grep -q '^stopping as asked' "$D/$c.log"; then ended=stop
    else ended=itself; fi
    RAN=$((RAN + 1)); v=PASS
    [ "$told" = "$want" ] && [ "$ended" = "$how" ] && [ $rc = 0 ] || v=FAIL
    if [ "$mode" = record ]; then
        ffprobe -v error -select_streams v -count_frames -show_entries stream=duration,nb_read_frames -of csv=p=0 "$out" > "$D/$c.ffprobe" 2>&1 || v=FAIL
        if [ "$c" = recstop ]; then
            local kept all; kept=$(cut -d, -f2 "$D/recstop.ffprobe" | head -1); all=$(cut -d, -f2 "$D/gonerec.ffprobe" | head -1)
            [ "${kept:-0}" -ge "$((${all:-999} - 5))" ] 2> /dev/null || v=FAIL
        fi
        [ -s "$D/$c.ffprobe" ] || v=FAIL
        ended="$ended; its file: $(paste -sd' ' "$D/$c.ffprobe" | cut -c1-120)"
    fi
    [ $v = PASS ] || FAILED=$((FAILED + 1))
    echo "$v $c: told [$told], expected [$want]; ended: $ended, expected $how; exit $rc" >> "$D/verdict.txt"
}
one gone encoded itself "$GONE" TWOENC_GONE_AT=4
one gonerec record itself "$GONE" TWOENC_GONE_AT=4
one recstop record itself "$GONE" TWOENC_GONE_AT=4 TWOENC_STOP_WHEN_TOLD=1
one nonode encoded itself "$GONE" TWOENC_NODE=999999
one nocreate encoded destroyed "Could not connect to the compositor's stream: Failed to connect to PipeWire" TWOENC_DELETE_AT=3 PIPEWIRE_REMOTE=not-there
one saturated encoded itself "$NOOUT|Could not restart the video encoder" TWOENC_BITRATE_AT=8
one satstop encoded stop "$NOOUT"
one unreadable encoded stop "The compositor's stream has given buffers without memory to read for a second"
one stopfault encoded stop "" TWOENC_TOUCH_AT_STOP="$D/stopfault.filter"
one appgone record application "" TWOENC_APP_GONE_AT=6
kill $EYES 2> /dev/null
echo "VERDICT: $([ $FAILED = 0 ] && echo PASS || echo FAIL) ($((RAN - FAILED)) of $RAN cases as expected)" >> "$D/verdict.txt"
cat "$D/verdict.txt"
[ $FAILED = 0 ]
