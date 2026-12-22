#!/bin/bash
# Row 888, step 5: in the rig's session (session.sh, ROWSET=twoenc), the consumers KRdp and Spectacle are, without
# anyone naming a frame packing: the encoded stream (H.264 Main and Baseline) and the record (an MP4), each for SECONDS
# on the session's one screen with the rig's still two-colour client on it. KPIPEWIRE_FORCE_ENCODER is the run's encoder.
# Usage: session-twoenc.sh OUT_DIR
set -u
OUT=${1:?out}
D=$OUT/twoenc
mkdir -p "$D"
SECONDS_EACH=8
/build2/eyes-client --output Virtual-0 > "$D/eyes-client.log" 2>&1 &
EYES=$!
sleep 3
for kind in encoded-main encoded-baseline record; do
    case $kind in
    encoded-main) args=(encoded "$D/$kind.h264" $SECONDS_EACH H264Main) ;;
    encoded-baseline) args=(encoded "$D/$kind.h264" $SECONDS_EACH H264Baseline) ;;
    record) args=(record "$D/$kind.mp4" $SECONDS_EACH) ;;
    esac
    echo "$kind start $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
    # continuation 3: no constant rate, as KRdp and Spectacle encode (neither calls setConstantFramerate; round two's harness
    # asked for one, as the Throw does, and round three changed that path's pace)
    # ENCODER=h264_nvenc_processor (continuation 3): NVENC with the conversion on the processor
    # (KPIPEWIRE_NVENC_CONVERSION=processor, a switch of +stereo3d20), so no card conversion settles and no encoder is remade
    # inside the 8 s: the comparison is then free of the remake's moment, which the compile cache sets
    ENC=${ENCODER:-libx264}; CONV=
    [ "$ENC" = h264_nvenc_processor ] && ENC=h264_nvenc && CONV=processor
    TWOENC_CONSTANT=0 KPIPEWIRE_NVENC_CONVERSION=$CONV KPIPEWIRE_FORCE_ENCODER=$ENC QT_LOGGING_RULES='kpipewire_record_logging.debug=true' \
        timeout 60 /build2/twoenc-build/twoenc "${args[@]}" > "$D/$kind.log" 2>&1
    echo "$kind exit $? $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$D/times.txt"
done
ffmpeg -v error -i "$D/record.mp4" -map 0:v:0 -c copy -bsf:v h264_mp4toannexb -f h264 "$D/record.h264" > "$D/record-annexb.log" 2>&1
echo "annexb exit $?" >> "$D/times.txt"
kill $EYES 2> /dev/null
sha256sum "$D"/*.h264 "$D"/*.mp4 > "$D/sha256.txt" 2>&1
exit 0
