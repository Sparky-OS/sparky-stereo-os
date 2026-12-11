#!/bin/bash
# Diagnosis for the converter route (row 682): the person's PipeWire restarted with the adapter's, the converter's, the V4L2
# source's and the link's debug log, the camera plugged in again, one client of KIND (raw: video/x-raw, no size or rate; none:
# no caps) in the camera state never; the daemon's log of that client kept as /results/adapterlog-KIND.txt.
. /kit/uvc-gadget-guest/rows/common.sh
KIND=${KIND:-raw}
mkdir -p /home/person/.config/systemd/user/pipewire.service.d
printf '[Service]\nEnvironment=PIPEWIRE_DEBUG=spa.videoadapter:5,spa.videoconvert.ffmpeg:5,spa.v4l2:4,pw.link:5,pw.context:4\n' \
	>/home/person/.config/systemd/user/pipewire.service.d/debug.conf
chown -R person:person /home/person/.config  # all of it: a ~/.config made here by root leaves the Camera page's store unwritable
P systemctl --user daemon-reload
P systemctl --user restart pipewire wireplumber
sleep 3
state never
mark "alog-$KIND"
start=$(date -u '+%F %T')
for k in raw none; do
	case $k in
	raw) P timeout 20 gst-launch-1.0 -v pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! video/x-raw ! fakesink >"/results/adapterlog-client-$k.txt" 2>&1 ;;
	none) P timeout 20 gst-launch-1.0 -v pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! fakesink >"/results/adapterlog-client-$k.txt" 2>&1 ;;
	esac
	sleep 2
	echo "$k: camera streamed [$(since "alog-$KIND" | grep ' COMMIT ' | tail -n1 | sed 's/.* COMMIT //')]; client caps $(grep -o 'pipewiresrc0.GstPad:src: caps = [^;]*' "/results/adapterlog-client-$k.txt" | tail -n1 | cut -c40-200)"
	mark "alog-$KIND-$k-done"
done
journalctl --no-pager -o short-monotonic _UID=1000 --since "$start UTC" | grep -E 'videoadapter|videoconvert|v4l2|pw.link|pw.context' >"/results/adapterlog-$KIND.txt"
wc -l "/results/adapterlog-$KIND.txt"
