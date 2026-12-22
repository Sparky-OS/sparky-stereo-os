#!/bin/bash
set -u
export DOCKER_HOST=${DOCKER_HOST:?the Docker socket}
S=${RIG_SCRATCH:?the builds folder}
L=${RIG_DIR:?the evidence folder}
HERE=$(cd "$(dirname "$0")" && pwd)
name=${RIG_PREFIX:-dlna-rig}-queue-$(date -u +%H%M%S)
BUILD=${THROW_BUILD:-throw-build}
SOURCE=${THROW_COPY:-throw-src}
cat "$S/build2/throw-usr-install/BUILT-FROM"
timeout 90 docker run --name "$name" --network none --pull=never --ulimit core=1 --cpus 2 -v "$HERE:/test:ro" -v "$S/build2:/out:ro" -v "$S/build2/$SOURCE:/throw:ro" -e BUILD="$BUILD" "${RIG_IMAGE:-dlna-rig:1}" bash -ec '
set -o pipefail
cp -a /out/kpw-install/. /
ldconfig
cd "/out/$BUILD"
ninja -t commands bin/sparky-stereo-throwd >/tmp/build
define=
if grep -q maxWriteSize /throw/src/streamer.h; then define=-DHAVE_RESERVATION; fi
grep " -c /throw/src/main.cpp" /tmp/build | sed "s@ -MD .*@ -I/throw/src -fno-access-control $define -c /test/queue.cpp -o /tmp/test.o@" | bash -e
tail -1 /tmp/build | sed "s@src/CMakeFiles/sparky-stereo-throwd.dir/main.cpp.o@/tmp/test.o@;s@-o bin/sparky-stereo-throwd@-o /tmp/test@" | bash -e
ffmpeg -v error -f lavfi -i testsrc2=size=640x360:rate=30 -frames:v 2 -c:v libx264 -preset ultrafast -threads 2 -x264-params aud=1:keyint=30:bframes=0 -f h264 /tmp/frame.h264
if [ -n "$define" ]; then ffmpeg -v error -f lavfi -i testsrc2=size=640x360:rate=30 -frames:v 2 -c:v libx265 -preset ultrafast -x265-params pools=none:frame-threads=1:log-level=error:aud=1:keyint=30:bframes=0 -f hevc /tmp/frame.hevc; fi
if [ -n "$define" ]; then
    for f in /tmp/frame.h264 /tmp/frame.hevc; do
        types=$(ffprobe -v error -select_streams v -show_entries frame=pict_type -of csv=p=0 "$f" | cut -c1 | tr -d "\n")
        echo "$f access units $types"
        test "$types" = IP
    done
fi
/tmp/test
if [ -z "$define" ]; then exit 0; fi
for f in /tmp/receiver-*; do
    frames=$(ffprobe -v error -select_streams v -count_frames -show_entries stream=nb_read_frames -of csv=p=0 "$f" | sed -n "1{s/,.*//;p;}")
    echo "$f frames $frames"
    test "$frames" -ge 100
    ffmpeg -v error -xerror -threads 2 -i "$f" -enc_time_base demux -fps_mode passthrough -f null -
done
echo "VERDICT: PASS (queue, reservation and decoder)"'
rc=$?
if test "$rc" -ne 0; then echo "VERDICT: FAIL ($rc)"; fi
docker inspect -f '{{.Id}}' "$name" >> "$L/.container-ids"
docker rm "$name"
exit $rc
