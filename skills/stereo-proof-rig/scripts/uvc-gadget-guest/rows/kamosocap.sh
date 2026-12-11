#!/bin/bash
# Row 682, continuation 7: Kamoso through the camera node PipeWire's adapter makes, in each camera state: the mode the camera
# streamed for it (the feeder's COMMIT), a frame of its window beside the camera's own picture (kamoso-STATE.png and
# camera-STATE.png in /results), a photo (Return, Kamoso's photo mode), a short video (its video mode, about 4 s) and one
# effect (the effects drawer, "Edge" of edgetv, then a photo), each file's size read with ffprobe. Kamoso is driven with
# xdotool on Xvfb at 1280x800; KAMOSO_LAYOUT=1 only takes the window's picture and the positions of its controls.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
export DISPLAY=:77
X() { P env DISPLAY=:77 xdotool "$@"; }
shot() { P ffmpeg -nostdin -loglevel error -f x11grab -video_size 1280x800 -i :77 -frames:v 1 -y "$1" 2>/dev/null; cp "$1" /results/ 2>/dev/null; }
size_of() { ffprobe -v error -select_streams v:0 -show_entries stream=width,height,codec_name -of csv=p=0 "$1" 2>/dev/null | head -n1; }
newest() { ls -t "$1" 2>/dev/null | grep -E "$2" | head -n1; }
PICS=/home/person/Pictures
VIDS=/home/person/Videos
states=${KAMOSO_STATES:-$STATES}
for s in $states; do
	state "$s" >/dev/null
	w=$(want_of "$s"); size=$(echo "$w" | awk '{print $2}'); W=${size%x*}; HH=${size#*x}
	mark "kcap-$s"
	P sh -c 'Xvfb :77 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 & echo $! >/tmp/xvfb.pid'
	sleep 1
	P env -u QT_QUICK_BACKEND DISPLAY=:77 QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 timeout 120 kamoso >/tmp/kamoso-$s.txt 2>&1 &
	pid=$!
	waitfor 30 sh -c "sed -n '/^FEEDER MARK kcap-$s\$/,\$p' $FEEDLOG | grep -q STREAMON" || true
	sleep 8
	win=$(X search --sync --onlyvisible --name Kamoso 2>/dev/null | head -n1)
	X windowmove "$win" 0 0 windowsize "$win" 1280 800 2>/dev/null
	sleep 2
	shot "/tmp/kamoso-$s.png"
	got=$(committed "kcap-$s")
	grey=$(ffmpeg -nostdin -loglevel error -i "/tmp/kamoso-$s.png" -f rawvideo -pix_fmt gray - 2>/dev/null | python3 -c "import sys; print(len(set(sys.stdin.buffer.read())))")
	f=$(echo "$w" | awk '{print $1}')
	ffmpeg -nostdin -loglevel error -y $( [ "$f" = YUYV ] && echo "-f rawvideo -pix_fmt yuyv422 -s $size" ) -i "/var/lib/rig/frames/$f-$size-0.raw" "/results/camera-$s.png" 2>/dev/null
	if [ -n "${KAMOSO_LAYOUT:-}" ]; then
		echo "window $win: $(X getwindowgeometry "$win" 2>/dev/null | tr '\n' ' ')"
	else
		[ "$got" = "$w" ] && [ "${grey:-0}" -gt 64 ]
		row "kamoso-$s-viewfinder" $? "streamed [$got], the session's mode [$w]; grey levels in its window $grey"
		# a photo: Return triggers the last mode, photo at start
		before=$(newest "$PICS" '\.(jpg|jpeg|png)$')
		X key --window "$win" Return
		sleep 4
		photo=$(newest "$PICS" '\.(jpg|jpeg|png)$')
		ps=$( [ -n "$photo" ] && [ "$photo" != "$before" ] && size_of "$PICS/$photo")
		echo "$ps" | grep -q ",$W,$HH\$"
		row "kamoso-$s-photo" $? "photo [$photo] ($ps), the session's size $size"
		# a short video: the video mode's action (KAMOSO_VIDEO_AT), then Return to stop
		vbefore=$(newest "$VIDS" '\.(mkv|webm|mp4|ogv)$')
		X mousemove ${KAMOSO_VIDEO_AT:-640 770} click 1
		sleep 5
		X key --window "$win" Return
		sleep 5
		video=$(newest "$VIDS" '\.(mkv|webm|mp4|ogv)$')
		vs=$( [ -n "$video" ] && [ "$video" != "$vbefore" ] && size_of "$VIDS/$video")
		dur=$( [ -n "$video" ] && ffprobe -v error -show_entries format=duration -of csv=p=0 "$VIDS/$video" 2>/dev/null)
		echo "$vs" | grep -q ",$W,$HH\$"
		row "kamoso-$s-video" $? "video [$video] ($vs, ${dur:-?} s), the session's size $size"
		# one effect: the drawer's handle (KAMOSO_EFFECTS_AT), an effect (KAMOSO_EFFECT_AT), then a photo in photo mode
		X mousemove ${KAMOSO_PHOTO_AT:-560 770} click 1
		sleep 1
		X mousemove ${KAMOSO_EFFECTS_AT:-1265 400} click 1
		sleep 2
		X mousemove ${KAMOSO_EFFECT_AT:-1150 300} click 1
		sleep 3
		shot "/tmp/kamoso-$s-effect.png"
		X key --window "$win" Escape
		sleep 1
		before=$(newest "$PICS" '\.(jpg|jpeg|png)$')
		X key --window "$win" Return
		sleep 4
		ephoto=$(newest "$PICS" '\.(jpg|jpeg|png)$')
		es=$( [ -n "$ephoto" ] && [ "$ephoto" != "$before" ] && size_of "$PICS/$ephoto")
		# the effect changed the picture: the effect photo differs from the plain photo of the same mode
		diff=$( [ -n "$ephoto" ] && [ -n "$photo" ] && ffmpeg -nostdin -loglevel error -i "$PICS/$photo" -i "$PICS/$ephoto" -lavfi psnr=stats_file=- -f null - 2>/dev/null | sed -n 's/.*psnr_avg:\([0-9.inf]*\).*/\1/p' | head -n1)
		cp "$PICS/$photo" "/results/kamoso-$s-photo.${photo##*.}" 2>/dev/null
		cp "$PICS/$ephoto" "/results/kamoso-$s-effect-photo.${ephoto##*.}" 2>/dev/null
		echo "$es" | grep -q ",$W,$HH\$" && [ -n "$diff" ] && [ "$diff" != inf ] && python3 -c "import sys; sys.exit(0 if float('$diff') < 40 else 1)"
		row "kamoso-$s-effect" $? "effect photo [$ephoto] ($es); PSNR against the plain photo ${diff:-none} dB (an effect changes the picture)"
	fi
	kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
	kill "$(cat /tmp/xvfb.pid)" 2>/dev/null
	sleep 1
	echo "kamoso log: $(grep -ciE 'critical|error' /tmp/kamoso-$s.txt) critical or error lines"
done
