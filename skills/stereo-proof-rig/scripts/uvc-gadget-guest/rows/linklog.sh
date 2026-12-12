#!/bin/bash
# The converter route on the real driver (row 682, continuation 7): PipeWire's debug log of the adapter, the converter, the
# V4L2 source and the links, with each client's own log, for the cases the engine probe left open: a camera holding a raw
# mode (YUYV 1280x720 at 10) asked by a client with no caps and by a raw-only client, and Kamoso (camerabin on pipewiresrc,
# with GStreamer's caps and camera bin categories) on a camera holding Motion-JPEG and one holding YUYV. Logs in /results.
. /kit/uvc-gadget-guest/rows/common.sh
mkdir -p /home/person/.config/systemd/user/pipewire.service.d
printf '[Service]\nEnvironment=PIPEWIRE_DEBUG=spa.videoadapter:5,spa.videoconvert.ffmpeg:5,spa.v4l2:4,pw.link:5,pw.node:4\n' \
	>/home/person/.config/systemd/user/pipewire.service.d/debug.conf
chown -R person:person /home/person/.config  # all of it: a ~/.config made here by root leaves the Camera page's store unwritable
P systemctl --user daemon-reload
P systemctl --user restart pipewire wireplumber
sleep 3
daemon_log() { journalctl --no-pager -o short-monotonic _UID=1000 --since "$1 UTC" | grep -E 'videoadapter|videoconvert|spa.v4l2|pw.link|pw.node' >"$2"; }
for k in yuyv720-none yuyv720-raw; do
	state yuyv720
	start=$(date -u '+%F %T')
	mark "link-$k"
	case $k in
	*-none) P env GST_DEBUG=pipewiresrc:5 timeout 20 gst-launch-1.0 -v pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=20 ! fakesink >"/results/linklog-client-$k.txt" 2>&1 ;;
	*-raw) P env GST_DEBUG=pipewiresrc:5 timeout 20 gst-launch-1.0 -v pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=20 ! video/x-raw ! fakesink >"/results/linklog-client-$k.txt" 2>&1 ;;
	esac
	echo "$k: exit $?; camera [$(since "link-$k" | grep -E ' COMMIT | STREAMON ' | tail -n2 | sed 's/^FEEDER [0-9.]* //' | tr '\n' '|')]; client caps [$(grep -o 'pipewiresrc0.GstPad:src: caps = [^;]*' "/results/linklog-client-$k.txt" | tail -n1 | cut -c1-140)]; client: $(grep -E '^ERROR|stream error' "/results/linklog-client-$k.txt" | head -n2 | tr '\n' ' ')"
	sleep 2
	daemon_log "$start" "/results/linklog-$k.txt"
	echo "   daemon log lines: $(wc -l <"/results/linklog-$k.txt")"
done
for s in never yuyv720; do
	state "$s" >/dev/null
	start=$(date -u '+%F %T')
	mark "link-kamoso-$s"
	P sh -c 'Xvfb :77 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 & echo $! >/tmp/xvfb.pid'
	sleep 1
	P env -u QT_QUICK_BACKEND DISPLAY=:77 QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 \
		GST_DEBUG=pipewiresrc:6,camerabin:5,wrappercamerabinsrc:5,basesrc:4,GST_CAPS:4 timeout 25 kamoso >"/results/linklog-kamoso-$s.txt" 2>&1 &
	pid=$!
	sleep 18
	kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
	kill "$(cat /tmp/xvfb.pid)" 2>/dev/null
	sleep 1
	echo "kamoso-$s: camera [$(since "link-kamoso-$s" | grep -E ' COMMIT | STREAMON ' | tail -n2 | sed 's/^FEEDER [0-9.]* //' | tr '\n' '|')]; client log lines $(wc -l <"/results/linklog-kamoso-$s.txt")"
	daemon_log "$start" "/results/linklog-kamoso-$s-daemon.txt"
	echo "   daemon log lines: $(wc -l <"/results/linklog-kamoso-$s-daemon.txt")"
done
rm -f /home/person/.config/systemd/user/pipewire.service.d/debug.conf
