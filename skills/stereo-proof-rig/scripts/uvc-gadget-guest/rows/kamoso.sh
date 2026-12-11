#!/bin/bash
# Row 682 on the real driver: Kamoso (GStreamer's camerabin on pipewiresrc) in each camera state, on Xvfb with Mesa's software
# renderer: the mode the camera streamed for it (the feeder's COMMIT), and a frame of its window (kamoso-STATE.png in /results)
# with the number of grey levels in it (a picture, not an empty viewfinder).
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
for s in $STATES; do
	state "$s" >/dev/null
	w=$(want_of "$s")
	mark "kamoso-$s"
	P sh -c 'Xvfb :77 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 & echo $! >/tmp/xvfb.pid'
	sleep 1
	P env -u QT_QUICK_BACKEND DISPLAY=:77 QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 timeout 45 kamoso >/tmp/kamoso-$s.txt 2>&1 &
	pid=$!
	waitfor 30 sh -c "sed -n '/^FEEDER MARK kamoso-$s\$/,\$p' $FEEDLOG | grep -q STREAMON" || true
	sleep 10
	P ffmpeg -nostdin -loglevel error -f x11grab -video_size 1280x800 -i :77 -frames:v 1 -y "/tmp/kamoso-$s.png" 2>>/tmp/kamoso-$s.txt
	cp "/tmp/kamoso-$s.png" /results/ 2>/dev/null
	kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
	kill "$(cat /tmp/xvfb.pid)" 2>/dev/null
	sleep 1
	got=$(committed "kamoso-$s")
	# grey levels of the viewfinder alone (below the toolbar, above the packing line), not of the window's text
	grey=$(ffmpeg -nostdin -loglevel error -i "/tmp/kamoso-$s.png" -vf crop=640:400:20:60 -f rawvideo -pix_fmt gray - 2>/dev/null | python3 -c "import sys; print(len(set(sys.stdin.buffer.read())))")
	crit=$(grep -c -i critical "/tmp/kamoso-$s.txt")
	if [ "$got" = "$w" ] && [ "${grey:-0}" -gt 64 ]; then
		row "kamoso-$s" 0 "streamed [$got], the session's mode [$w]; grey levels in its window $grey; $crit critical lines"
	else
		gap "kamoso-$s" "streamed [$got], the session's mode [$w]; grey levels in its window ${grey:-none}; $crit critical lines"
	fi
done
