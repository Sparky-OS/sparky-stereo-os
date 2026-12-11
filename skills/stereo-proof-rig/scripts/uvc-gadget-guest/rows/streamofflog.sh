#!/bin/bash
# Diagnosis for the stream-off row (row 682, continuation 8): the person's PipeWire restarted with the node's, the adapter's,
# the converter's and the V4L2 source's debug log; one program with no caps streams 30 buffers in the camera state never and
# ends; the daemon's log from its start to 8 s after its end is kept as /results/streamofflog.txt, with the feeder's lines.
. /kit/uvc-gadget-guest/rows/common.sh
D=/home/person/.config/systemd/user/pipewire.service.d
mkdir -p $D
printf '[Service]\nEnvironment=PIPEWIRE_DEBUG=pw.node:4,pw.context:4,spa.videoadapter:4,spa.videoconvert.ffmpeg:3,spa.v4l2:4\n' >$D/soff-debug.conf
chown -R person:person /home/person/.config  # all of it: a ~/.config made here by root leaves the Camera page's store unwritable
P systemctl --user daemon-reload
P systemctl --user restart pipewire wireplumber
sleep 3
state never
sleep 2
mark soff-log
start=$(date -u '+%F %T')
P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! fakesink >/dev/null 2>&1
echo "program ended $(date -u +%T.%N | cut -c1-12) (monotonic $(python3 -c 'import time; print("%.1f" % (time.monotonic() * 1000))'))"
sleep 8
since soff-log | grep -E 'STREAMON|STREAMOFF' | sed 's/^/feeder: /'
journalctl --no-pager -o short-precise _UID=1000 --since "$start UTC" | grep -E 'pw.node|pw.context|videoadapter|v4l2|videoconvert' >/results/streamofflog.txt
wc -l /results/streamofflog.txt
grep -E 'set state|idle|suspend|pause|Pause|command|stopping|starting|STREAMOFF|stream' /results/streamofflog.txt | grep -v 'pw-dump' | cut -c1-220 | head -80
rm -f $D/soff-debug.conf
P systemctl --user daemon-reload
P systemctl --user restart pipewire wireplumber
sleep 3
