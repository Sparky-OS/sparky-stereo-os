#!/bin/bash
# Row 682, continuation 7: Kamoso through the camera node PipeWire's adapter makes, in each camera state: the mode the camera
# streamed for it (the feeder's COMMIT), a frame of its window beside the camera's own picture (kamoso-STATE.png and
# camera-STATE.png in /results), a photo (Return, Kamoso's photo mode), a short video (its video mode, about 4 s) and one
# effect (the effects drawer, its handle at the header's left end, then "Grayscale", then a photo), each file's size read
# with ffprobe. Kamoso is driven with
# xdotool on Xvfb at 1280x800; KAMOSO_LAYOUT=1 only takes the window's picture and the positions of its controls.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
export DISPLAY=:77
X() { P env DISPLAY=:77 xdotool "$@" 2>/dev/null; }
# keys go through XTEST to the focused window: Qt drops events sent to a window (xdotool key --window, XSendEvent)
press() { X windowfocus --sync "$win"; X key "$1"; }
shot() { P ffmpeg -nostdin -loglevel error -f x11grab -video_size 1280x800 -i :77 -frames:v 1 -y "$1" 2>/dev/null; cp "$1" /results/ 2>/dev/null; }
size_of() { ffprobe -v error -select_streams v:0 -show_entries stream=width,height,codec_name -of csv=p=0 "$1" 2>/dev/null | head -n1; }
newest() { ls -t "$1" 2>/dev/null | grep -E "$2" | head -n1; }
PICS=/home/person/Pictures
VIDS=/home/person/Videos
# Kamoso saves into the person's Pictures and Videos folders and refuses with a window when they do not exist
P mkdir -p "$PICS" "$VIDS"
# camerabin records sound beside the picture: the guest has no sound card, so a silent virtual microphone is the session's
# source (without it the recording fails, its file stays empty, and Kamoso's video mode toggles until its QML overflows)
P pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=rig-mic node.description="Rig microphone" media.class=Audio/Source/Virtual object.linger=true audio.position=[ FL FR ] }' >/dev/null 2>&1
sleep 1
echo "audio sources: $(P pw-dump 2>/dev/null | grep -c '"media.class": "Audio/Source')"
states=${KAMOSO_STATES:-$STATES}
for s in $states; do
	state "$s" >/dev/null
	w=$(want_of "$s"); size=$(echo "$w" | awk '{print $2}'); W=${size%x*}; HH=${size#*x}
	mark "kcap-$s"
	P sh -c 'Xvfb :77 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 & echo $! >/tmp/xvfb.pid'
	sleep 1
	# Kamoso's resident memory every second while the state runs (the guest has 6 GiB and no swap; in continuation 8's rerun
	# the kernel killed Kamoso for memory at the effect step of the largest mode)
	# each growth of 256 MiB is also printed into the row's output as it happens: a guest out of memory stops writing to the
	# shared folder, so a summary at the end may never arrive
	(last=0; while :; do r=$(ps -o rss= -C kamoso 2>/dev/null | sort -n | tail -n1 | tr -d ' '); [ -n "$r" ] || r=0
		echo "$r" >>"/tmp/kamoso-rss-$s.txt"
		[ "$r" -ge $((last + 262144)) ] && { echo "kamoso-$s: resident $((r / 1024)) MiB at $(date -u +%T)"; last=$r; }
		sleep 1; done) &
	rsspid=$!
	start_kamoso() {
		# every line Qt prints carries its UTC time (continuation 11: Kamoso's lines against PipeWire's journal and the
		# feeder); KAMOSO_GST_DEBUG (a GST_DEBUG value) keeps GStreamer's log of each start in a file of its own, joined at the end
		echo "== kamoso start $(date -u +%T.%3N)" >>/tmp/kamoso-$s.txt
		P env -u QT_QUICK_BACKEND DISPLAY=:77 QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 \
			"QT_MESSAGE_PATTERN=%{time hh:mm:ss.zzz} %{message}" \
			${KAMOSO_GST_DEBUG:+GST_DEBUG=$KAMOSO_GST_DEBUG GST_DEBUG_NO_COLOR=1 GST_DEBUG_FILE=/tmp/kamoso-gst-$s-$(date +%s%N).log} \
			timeout 120 kamoso >>/tmp/kamoso-$s.txt 2>&1 &
		pid=$!
		waitfor 30 sh -c "sed -n '/^FEEDER MARK kcap-$s\$/,\$p' $FEEDLOG | grep -q STREAMON" || true
		# on a loaded station Kamoso's window took longer than 20 s to show once, the search gave nothing, the window kept its
		# first size (700 wide) and the row's clicks fell beside its buttons: wait up to 60 s, then check the size it has
		local i geo=""
		for i in 1 2 3; do
			win=$(timeout 60 env DISPLAY=:77 runuser -u person -- xdotool search --sync --onlyvisible --name Kamoso 2>/dev/null | tail -n1)
			if [ -z "$win" ]; then
				# no window after 60 s: the threads of the Kamoso that shows none, once (continuation 11)
				local kp; kp=$(pgrep -u person -x kamoso | head -n1)
				if [ -n "$kp" ] && [ ! -e "/results/kamoso-$s-nowindow-bt.txt" ]; then
					timeout 60 gdb -p "$kp" -batch -ex 'thread apply all bt 25' >"/results/kamoso-$s-nowindow-bt.txt" 2>&1
					echo "kamoso-$s: no window after 60 s; the threads of Kamoso $kp in kamoso-$s-nowindow-bt.txt"
				fi
				continue
			fi
			X windowmove "$win" 0 0 windowsize "$win" 1280 800
			sleep 1
			geo=$(X getwindowgeometry "$win" | sed -n 's/.*Geometry: //p')
			[ "$geo" = 1280x800 ] && break
		done
		echo "kamoso-$s: window ${win:-none}, ${geo:-no geometry} after $i search(es)"
		# the largest mode is decoded and turned to RGBA in software in the guest: give the first pictures time
		sleep ${KAMOSO_WAIT:-15}
	}
	start_kamoso
	if ! kill -0 "$pid" 2>/dev/null; then
		# Kamoso ended by itself (a crash at its start was seen once in six starts at the largest mode): said, started once more
		echo "kamoso-$s: Kamoso ended by itself before its window was read ($(grep -c 'Segmentation fault' /tmp/kamoso-$s.txt) segmentation faults in its log); started once more"
		start_kamoso
	fi
	got=$(committed "kcap-$s")
	# grey levels of the viewfinder alone (below the toolbar, above the packing line), not of the window's text; a black
	# viewfinder is looked at again every 3 s for up to 30 s more (a loaded station), and the extra wait is said
	extra=0
	while :; do
		shot "/tmp/kamoso-$s.png"
		grey=$(ffmpeg -nostdin -loglevel error -i "/tmp/kamoso-$s.png" -vf crop=640:400:20:60 -f rawvideo -pix_fmt gray - 2>/dev/null | python3 -c "import sys; print(len(set(sys.stdin.buffer.read())))")
		[ "${grey:-0}" -gt 64 ] || [ "$extra" -ge 30 ] && break
		sleep 3; extra=$((extra + 3))
	done
	echo "kamoso-$s: viewfinder read after ${KAMOSO_WAIT:-15} s and $extra s more"
	f=$(echo "$w" | awk '{print $1}')
	ffmpeg -nostdin -loglevel error -y $( [ "$f" = YUYV ] && echo "-f rawvideo -pix_fmt yuyv422 -s $size" ) -i "/var/lib/rig/frames/$f-$size-0.raw" "/results/camera-$s.png" 2>/dev/null
	if [ -n "${KAMOSO_LAYOUT:-}" ]; then
		echo "window $win: $(X getwindowgeometry "$win" 2>/dev/null | tr '\n' ' ')"
		# the effects drawer (Kamoso's global drawer, on the left edge): its handle, then a drag from the edge
		X mousemove 20 22 click 1
		sleep 3
		shot "/tmp/kamoso-$s-drawer-click.png"
		X key Escape
		sleep 1
		X mousemove 2 400 mousedown 1 mousemove 60 400 mousemove 200 400 mousemove 400 400 mouseup 1
		sleep 3
		shot "/tmp/kamoso-$s-drawer-drag.png"
	else
		[ "$got" = "$w" ] && [ "${grey:-0}" -gt 64 ]
		row "kamoso-$s-viewfinder" $? "streamed [$got], the session's mode [$w]; grey levels in its window $grey"
		# a photo: Kamoso's "Take a Picture" action
		before=$(newest "$PICS" '\.(jpg|jpeg|png)$')
		X mousemove ${KAMOSO_PHOTO_AT:-627 22} click 1
		sleep 5
		photo=$(newest "$PICS" '\.(jpg|jpeg|png)$')
		# a photo counts only when it is new (the newest file may be the last state's)
		[ "$photo" = "$before" ] && photo=""
		ps=$( [ -n "$photo" ] && size_of "$PICS/$photo")
		echo "$ps" | grep -q ",$W,$HH\$"
		row "kamoso-$s-photo" $? "photo [$photo] ($ps), the session's size $size"
		# a short video: "Record a Video", about 6 s, then "Stop Recording" in its place, and time to close the file
		vbefore=$(newest "$VIDS" '\.(mkv|webm|mp4|ogv)$')
		X mousemove ${KAMOSO_VIDEO_AT:-525 22} click 1
		sleep 6
		shot "/tmp/kamoso-$s-recording.png"
		X mousemove ${KAMOSO_VIDEO_AT:-525 22} click 1
		sleep 8
		video=$(newest "$VIDS" '\.(mkv|webm|mp4|ogv)$')
		[ "$video" = "$vbefore" ] && video=""
		vs=$( [ -n "$video" ] && size_of "$VIDS/$video")
		# Kamoso closes the file after the stop; on a loaded station its duration was not written yet 8 s later ("N/A"):
		# read it again for up to 20 s, and a video counts only with a duration
		for i in $(seq 1 10); do
			dur=$( [ -n "$video" ] && ffprobe -v error -show_entries format=duration -of csv=p=0 "$VIDS/$video" 2>/dev/null)
			case $dur in ''|N/A) sleep 2 ;; *) break ;; esac
		done
		echo "$vs" | grep -q ",$W,$HH\$" && python3 -c "import sys; sys.exit(0 if float('${dur:-0}'.replace('N/A','0')) > 0.5 else 1)"
		row "kamoso-$s-video" $? "video [$video] ($vs, ${dur:-?} s), the session's size $size"
		# one effect: the drawer's handle (KAMOSO_EFFECTS_AT), an effect (KAMOSO_EFFECT_AT), then a photo
		# a click on the handle while Kamoso is still busy with the recording does not open the drawer (seen once in three
		# states): the drawer's white page is looked for under the handle, and the handle clicked again, up to three times
		tries=0
		while [ "$tries" -lt 3 ]; do
			tries=$((tries + 1))
			X mousemove ${KAMOSO_EFFECTS_AT:-20 22} click 1
			sleep 2
			shot /tmp/kamoso-drawer.png
			white=$(ffmpeg -nostdin -loglevel error -i /tmp/kamoso-drawer.png -vf crop=340:140:5:60 -f rawvideo -pix_fmt gray - 2>/dev/null |
				python3 -c "import sys; b=sys.stdin.buffer.read(); print(int(100*sum(1 for x in b if x > 230)/max(len(b),1)))")
			[ "${white:-0}" -ge 50 ] && break
		done
		echo "effects drawer: ${white:-0} % white under the handle after $tries click(s)"
		X mousemove ${KAMOSO_EFFECT_AT:-177 610} click 1
		sleep 3
		shot "/tmp/kamoso-$s-effect.png"
		# the drawer is modal: a click beside it closes it
		X mousemove 1100 400 click 1
		sleep 2
		before=$(newest "$PICS" '\.(jpg|jpeg|png)$')
		X mousemove ${KAMOSO_PHOTO_AT:-627 22} click 1
		sleep 5
		ephoto=$(newest "$PICS" '\.(jpg|jpeg|png)$')
		es=$( [ -n "$ephoto" ] && [ "$ephoto" != "$before" ] && size_of "$PICS/$ephoto")
		# the effect is Grayscale: the effect photo has no colour left while the plain photo of the same mode has it (a
		# difference between the two photos alone is no proof: the camera's test picture moves, so two photos of it differ)
		sat() { ffmpeg -nostdin -i "$1" -vf signalstats,metadata=print:key=lavfi.signalstats.SATAVG -f null - 2>&1 | grep -o 'SATAVG=[0-9.]*' | tail -n1 | cut -d= -f2; }
		psat=$( [ -n "$photo" ] && sat "$PICS/$photo")
		esat=$( [ -n "$ephoto" ] && [ "$ephoto" != "$before" ] && sat "$PICS/$ephoto")
		cp "$PICS/$photo" "/results/kamoso-$s-photo.${photo##*.}" 2>/dev/null
		cp "$PICS/$ephoto" "/results/kamoso-$s-effect-photo.${ephoto##*.}" 2>/dev/null
		echo "$es" | grep -q ",$W,$HH\$" && [ -n "$psat" ] && [ -n "$esat" ] && python3 -c "import sys; sys.exit(0 if float('$esat') < 2 and float('$psat') > 20 else 1)"
		row "kamoso-$s-effect" $? "effect photo [$ephoto] ($es); mean saturation ${esat:-none}, the plain photo's ${psat:-none} (Grayscale leaves none)"
	fi
	# Kamoso is ended by name before its display goes (kill $! ends only the subshell; Kamoso then died on the lost display
	# with a segmentation fault in its log)
	kill "$pid" 2>/dev/null; endprog kamoso; wait "$pid" 2>/dev/null
	kill "$(cat /tmp/xvfb.pid)" 2>/dev/null
	sleep 1
	kill "$rsspid" 2>/dev/null
	peak=$(sort -n "/tmp/kamoso-rss-$s.txt" 2>/dev/null | tail -n1 | tr -d ' ')
	echo "kamoso-$s: largest resident memory $(( ${peak:-0} / 1024 )) MiB; the kernel's memory kills since boot: $(dmesg | grep -c 'Out of memory: Killed')"
	echo "kamoso log: $(grep -ciE 'critical|error' /tmp/kamoso-$s.txt) critical or error lines"
	cp "/tmp/kamoso-$s.txt" "/results/kamoso-$s-log.txt" 2>/dev/null
	# each Kamoso start wrote its own GStreamer log (GStreamer opens the file anew): kept in the order they started
	[ -z "${KAMOSO_GST_DEBUG:-}" ] || ls /tmp/kamoso-gst-"$s"-*.log 2>/dev/null | sort | xargs -r cat | gzip -c >"/results/kamoso-$s-gst.log.gz"
	rm -f /tmp/kamoso-gst-"$s"-*.log
	ls -la "$PICS" "$VIDS" >"/results/kamoso-$s-files.txt" 2>&1
done
