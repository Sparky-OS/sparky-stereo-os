#!/bin/bash
# The converter route's passthrough on the real driver (row 682): PipeWire's debug log of the adapter, the converter, the
# V4L2 source and the links, while one client that takes the held format (no caps, then image/jpeg) asks a freshly plugged
# camera in the state never. Each client's own output and the daemon's log of it are kept in /results.
. /kit/uvc-gadget-guest/rows/common.sh
mkdir -p /home/person/.config/systemd/user/pipewire.service.d
printf '[Service]\nEnvironment=PIPEWIRE_DEBUG=spa.videoadapter:5,spa.videoconvert.ffmpeg:5,spa.v4l2:5,pw.link:5,pw.node:4\n' \
	>/home/person/.config/systemd/user/pipewire.service.d/debug.conf
chown -R person:person /home/person/.config  # all of it: a ~/.config made here by root leaves the Camera page's store unwritable
P systemctl --user daemon-reload
P systemctl --user restart pipewire wireplumber
sleep 3
for k in none jpeg; do
	state never
	start=$(date -u '+%F %T')
	mark "pass-$k"
	case $k in
	none) P env GST_DEBUG=pipewiresrc:5 timeout 20 gst-launch-1.0 -v pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=20 ! fakesink >"/results/passlog-client-$k.txt" 2>&1 ;;
	jpeg) P env GST_DEBUG=pipewiresrc:5 timeout 20 gst-launch-1.0 -v pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=20 ! image/jpeg ! fakesink >"/results/passlog-client-$k.txt" 2>&1 ;;
	esac
	echo "$k: exit $?; camera [$(since "pass-$k" | grep -E ' COMMIT | STREAMON ' | tail -n2 | sed 's/^FEEDER [0-9.]* //' | tr '\n' '|')]; client: $(grep -E '^ERROR|stream error' "/results/passlog-client-$k.txt" | head -n2 | tr '\n' ' ')"
	sleep 2
	journalctl --no-pager -o short-monotonic _UID=1000 --since "$start UTC" | grep -E 'videoadapter|videoconvert|spa.v4l2|pw.link|pw.node' >"/results/passlog-$k.txt"
	echo "   daemon log lines: $(wc -l <"/results/passlog-$k.txt"); errors: $(grep -cE ' E |error' "/results/passlog-$k.txt")"
done
