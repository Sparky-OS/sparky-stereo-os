#!/bin/bash
# Row 682 on the real driver: camera nodes made through PipeWire's video adapter with its FFmpeg converter (the held builds:
# PipeWire +stereo3d5, sparky-stereo-camera 0.1.5's WirePlumber script; continuation 6's probe B rebuilds the converter
# plugin over them). In each camera state:
#   - a client that takes the held format (no caps; image/jpeg on a compressed mode): what the camera streamed, what the client
#     received, and whether the frames are the camera's own bytes (untouched: no decoder ran);
#   - a raw-only client (video/x-raw, no size or rate): what the camera streamed, the client's caps, and its picture against
#     the camera's (PSNR of the decoded frame against the feeder's picture at the client's size); it passes when the camera
#     streamed the session's mode and the client got the session's size;
#   - a client naming its own mode (YUY2 640x480 at 30);
#   - PipeWire's processor time over 5 s while the raw-only client streams.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
echo "== the camera's node: $(pwjson | python3 -c "
import json,sys
for o in json.load(sys.stdin):
    p=((o.get('info') or {}).get('props') or {})
    if p.get('api.v4l2.path')=='$H' and p.get('media.class')=='Video/Source':
        print('factory', p.get('factory.name'), '| converter', p.get('video.adapt.converter'), '| error', p.get('sparky.camera.converter.error'))
        break")"
pwpid() { pgrep -u person -x pipewire | head -n1; }
cpu_ms() { awk '{print ($14 + $15) * 1000 / '"$(getconf CLK_TCK)"'}' "/proc/$1/stat"; }
client() { # client LABEL CAPS N: a pipewiresrc client saving N buffers; prints the caps it negotiated
	local label=$1 caps=$2 n=$3
	rm -rf "/tmp/c-$label"; mkdir -p "/tmp/c-$label"; chmod 777 "/tmp/c-$label"
	if [ -n "$caps" ]; then
		P timeout 40 gst-launch-1.0 -v pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers="$n" ! "$caps" ! multifilesink location="/tmp/c-$label/%03d.bin" >"/tmp/c-$label.log" 2>&1
	else
		P timeout 40 gst-launch-1.0 -v pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers="$n" ! multifilesink location="/tmp/c-$label/%03d.bin" >"/tmp/c-$label.log" 2>&1
	fi
	grep -o 'pipewiresrc0.GstPad:src: caps = [^;]*' "/tmp/c-$label.log" | tail -n1 | sed 's/.*caps = //' | cut -c1-160
}
untouched() { # untouched LABEL FOURCC WxH: buffers identical to one of the feeder's pictures of that mode / buffers saved
	local ok=0 all=0 f k
	for f in /tmp/c-$1/*.bin; do
		[ -e "$f" ] || continue
		all=$((all + 1))
		for k in 0 1 2 3 4 5 6 7; do cmp -s "$f" "/var/lib/rig/frames/$2-$3-$k.raw" && { ok=$((ok + 1)); break; }; done
	done
	echo "$ok/$all"
}
psnr() { # psnr LABEL W H CAMMODE: the best PSNR of the client's last I420 frame against the camera's eight pictures scaled to W x H
	local f best=0 k v
	f=$(ls /tmp/c-$1/*.bin 2>/dev/null | tail -n1)
	[ -n "$f" ] || { echo none; return; }
	for k in 0 1 2 3 4 5 6 7; do
		v=$(ffmpeg -nostdin -loglevel error -f rawvideo -pix_fmt yuv420p -s "$2x$3" -i "$f" \
			-i "/var/lib/rig/frames/$4-$k.raw" -lavfi "[1:v]scale=$2:$3,format=yuv420p[r];[0:v][r]psnr=stats_file=-" -f null - 2>/dev/null |
			sed -n 's/.*psnr_avg:\([0-9.inf]*\).*/\1/p' | head -n1)
		[ "$v" = inf ] && v=99
		python3 -c "import sys; sys.exit(0 if float('${v:-0}') > float('$best') else 1)" 2>/dev/null && best=$v
	done
	echo "$best"
}
for s in $STATES; do
	echo "== state $s"
	state "$s"
	w=$(want_of "$s"); four=${w%% *}; rest=${w#* }; size=${rest%% *}
	mark "cv-$s-none"
	caps=$(client "$s-none" "" 20); got=$(committed "cv-$s-none")
	u=$(untouched "$s-none" "$four" "$size")
	[ "$got" = "$w" ] && [ "${u%%/*}" -gt 0 ] && [ "${u%%/*}" = "${u##*/}" ]
	row "convert-$s-no-caps" $? "camera streamed [$got] (session [$w]); client caps [$caps]; buffers identical to the camera's pictures: $u"
	if [ "$four" = MJPG ]; then
		state "$s" >/dev/null
		mark "cv-$s-jpeg"
		caps=$(client "$s-jpeg" image/jpeg 20); got=$(committed "cv-$s-jpeg")
		u=$(untouched "$s-jpeg" MJPG "$size")
		[ "$got" = "$w" ] && [ "${u%%/*}" -gt 0 ] && [ "${u%%/*}" = "${u##*/}" ]
		row "convert-$s-image-jpeg" $? "camera streamed [$got]; client caps [$caps]; buffers identical to the camera's pictures: $u"
	fi
	state "$s" >/dev/null
	mark "cv-$s-raw"
	p=$(pwpid); c0=$(cpu_ms "$p")
	caps=$(client "$s-raw" video/x-raw 60)
	c1=$(cpu_ms "$p")
	got=$(committed "cv-$s-raw")
	cw=$(echo "$caps" | sed -n 's/.*width=(int)\([0-9]*\).*/\1/p'); chh=$(echo "$caps" | sed -n 's/.*height=(int)\([0-9]*\).*/\1/p')
	cm=$(echo "$got" | awk '{print $1"-"$2}')
	q=$(psnr "$s-raw" "${cw:-0}" "${chh:-0}" "$cm")
	[ "$got" = "$w" ] && [ "${cw:-0}x${chh:-0}" = "$size" ]
	row "convert-$s-raw-only" $? "camera streamed [$got] (session [$w]); client caps [$caps]; PSNR against the camera's picture $q dB; PipeWire's processor time for 60 buffers: $(python3 -c "print(round($c1 - $c0))") ms"
	state "$s" >/dev/null
	mark "cv-$s-own"
	caps=$(client "$s-own" "video/x-raw,format=YUY2,width=640,height=480,framerate=30/1" 20); got=$(committed "cv-$s-own")
	[ "$got" = "YUYV 640x480 30" ]; row "convert-$s-own-mode" $? "camera streamed [$got]; client caps [$caps]"
done
echo "== PipeWire's processor time over 5 s"
p=$(pwpid)
state never >/dev/null
c0=$(cpu_ms "$p"); sleep 5; c1=$(cpu_ms "$p")
echo "no client: $(python3 -c "print(round($c1 - $c0))") ms"
for s in mjpg720 never; do
	state "$s" >/dev/null
	mark "cpu-$s"
	P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" ! video/x-raw ! fakesink >/dev/null 2>&1 &
	g=$!
	sleep 6
	c0=$(cpu_ms "$p"); sleep 5; c1=$(cpu_ms "$p")
	kill "$g" 2>/dev/null; wait "$g" 2>/dev/null
	echo "raw-only client, camera state $s, camera streaming [$(committed "cpu-$s")]: $(python3 -c "print(round($c1 - $c0))") ms in 5 s"
done
