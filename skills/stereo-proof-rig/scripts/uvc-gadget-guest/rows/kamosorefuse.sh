#!/bin/bash
# Row 682, continuation 11: a recording start that Kamoso refuses, on purpose and every time, so the action's answer to a
# refusal is measured without waiting for the camera to be late. The camera's packing is set to side by side on the Camera
# page (Kamoso then records the pair itself) and Kamoso's stereo encoder to VA-API H.264, which Kamoso refuses before it
# starts ("vah264enc cannot yet write the stereo recording mark. Choose x264."); a person reaches the same by choosing that
# encoder in Kamoso's drawer. Record is pressed twice, 8 s apart. Kamoso 26.04.0-1+stereo3d2 toggled its recording action
# tens of thousands of times at the first press until its QML overflowed; a Kamoso that answers a refusal right logs two
# "Recording action" lines per press (the refused start, then the action put back), says the reason once per press and
# shows "Record a Video" again.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
X() { P env DISPLAY=:77 xdotool "$@" 2>/dev/null; }
s=${KAMOSO_REFUSE_STATE:-yuyv720}
state "$s" >/dev/null
CLI packing "$CAM" sideBySideLeftFirst >/tmp/refuse-packing.txt 2>&1
echo "packing: $(CLI packing "$CAM" 2>&1 | head -n1)"
P mkdir -p /home/person/.config /home/person/Pictures /home/person/Videos
cp -a /home/person/.config/kamosorc /tmp/kamosorc.before 2>/dev/null || true
P sh -c 'printf "[WebcamSettings]\nstereoEncoder=vah264enc\n" >>/home/person/.config/kamosorc'
P pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=rig-mic node.description="Rig microphone" media.class=Audio/Source/Virtual object.linger=true audio.position=[ FL FR ] }' >/dev/null 2>&1
mark "krefuse-$s"
P sh -c 'Xvfb :77 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 & echo $! >/tmp/xvfb.pid'
sleep 1
log=/tmp/kamoso-refuse.txt
echo "== kamoso start $(date -u +%T.%3N)" >"$log"
P env -u QT_QUICK_BACKEND DISPLAY=:77 QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 \
	"QT_MESSAGE_PATTERN=%{time hh:mm:ss.zzz} %{message}" timeout 150 kamoso >>"$log" 2>&1 &
pid=$!
# the window, resized as kamosocap does (a window resized too early keeps its first size: three tries, the size read back)
for i in 1 2 3; do
	win=$(timeout 60 env DISPLAY=:77 runuser -u person -- xdotool search --sync --onlyvisible --name Kamoso 2>/dev/null | tail -n1)
	[ -n "$win" ] || continue
	X windowmove "$win" 0 0 windowsize "$win" 1280 800
	sleep 2
	geo=$(X getwindowgeometry "$win" | sed -n 's/.*Geometry: //p')
	[ "$geo" = 1280x800 ] && break
done
# the pair must be in the viewfinder before Record is pressed (the refusal measured is the encoder's, not a missing frame)
sleep ${KAMOSO_WAIT:-20}
# the toolbar is centred: "Record a Video" stands 115 px left of the window's middle (525 in a 1280 wide window, 235 in 700)
geo=$(X getwindowgeometry "$win" | sed -n 's/.*Geometry: //p'); w=${geo%x*}
rx=$(( ${w:-1280} / 2 - 115 ))
echo "window ${win:-none}, ${geo:-no geometry}; Record a Video at $rx,22"
P ffmpeg -nostdin -loglevel error -f x11grab -video_size 1280x800 -i :77 -frames:v 1 -y /results/kamoso-refuse-before.png 2>/dev/null
for press in 1 2; do
	before=$(grep -c 'Recording action' "$log")
	X mousemove ${KAMOSO_VIDEO_AT:-$rx 22} click 1
	sleep 8
	after=$(grep -c 'Recording action' "$log")
	P ffmpeg -nostdin -loglevel error -f x11grab -video_size 1280x800 -i :77 -frames:v 1 -y "/results/kamoso-refuse-$press.png" 2>/dev/null
	echo "press $press: $((after - before)) Recording action lines; $(grep -c 'Stereo recording requested' "$log") stereo recordings requested so far; $(grep -c 'Maximum call stack size exceeded' "$log") stack overflow lines so far; Kamoso $(kill -0 "$pid" 2>/dev/null && echo running || echo gone)"
done
total=$(grep -c 'Recording action' "$log")
over=$(grep -c 'Maximum call stack size exceeded' "$log")
asked=$(grep -c 'Stereo recording requested' "$log")
videos=$(find /home/person/Videos -newer /tmp/xvfb.pid -type f | wc -l)
# two presses, each a refused start (true, refused) and the action put back (false): four lines, no overflow, no video (the
# refusal is the encoder's when the pair was already shown, "Wait for a camera frame" when it was not: both are refusals)
[ "$total" -ge 2 ] && [ "$total" -le 4 ] && [ "$over" = 0 ] && [ "$videos" = 0 ]
row kamoso-refused-start $? "$total Recording action lines over two presses, $over stack overflow lines, $asked stereo recordings requested (each refused by its encoder), $videos new videos (none expected)"
kill "$pid" 2>/dev/null; endprog kamoso; wait "$pid" 2>/dev/null
kill "$(cat /tmp/xvfb.pid)" 2>/dev/null
cp "$log" /results/kamoso-refuse-log.txt
CLI packing "$CAM" mono >/dev/null 2>&1
if [ -e /tmp/kamosorc.before ]; then cp -a /tmp/kamosorc.before /home/person/.config/kamosorc; else rm -f /home/person/.config/kamosorc; fi
