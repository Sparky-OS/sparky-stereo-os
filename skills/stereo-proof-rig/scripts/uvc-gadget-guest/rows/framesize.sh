#!/bin/bash
# Row 682, continuation 8: the copy of a compressed frame gets buffers that hold the camera's largest frame. In the never
# state (the camera at MJPG 2592x1944 at 15, its own bound for a frame dwMaxVideoFrameBufferSize, which uvcvideo gives the
# V4L2 source's buffers), a client that takes the camera's own format (image/jpeg) is linked through the converter's copy;
# the converter's debug log gives the size of the buffers on each of its ports (impl_node_port_use_buffers). PASS when the
# client's buffers are at least the camera's, the client got its 30 buffers, and no frame was dropped for its size.
# The person's PipeWire runs with the converter's debug log for this row only; the drop-in is removed and PipeWire
# restarted at the end.
. /kit/uvc-gadget-guest/rows/common.sh
D=/home/person/.config/systemd/user/pipewire.service.d
mkdir -p $D
printf '[Service]\nEnvironment=PIPEWIRE_DEBUG=spa.videoconvert.ffmpeg:4\n' >$D/framesize-debug.conf
chown -R person:person /home/person/.config  # all of it: a ~/.config made here by root leaves the Camera page's store unwritable
P systemctl --user daemon-reload
P systemctl --user restart pipewire wireplumber
sleep 3
state never
mark fsz
start=$(date -u '+%F %T')
P timeout 30 gst-launch-1.0 -v pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! image/jpeg ! \
	fakesink silent=false >/tmp/framesize-client.txt 2>&1
rc=$?
sleep 1
got=$(committed fsz)
n=$(grep -c 'fakesink0.*chain' /tmp/framesize-client.txt)
journalctl --no-pager -o cat _UID=1000 --since "$start UTC" | grep -E 'use buffers|buffer [0-9]+: mem|does not fit|cut to' >/results/framesize-log.txt
# each "use buffers N on port D:P" is followed by its buffers' lines; the largest maxsize per direction
read -r inmax outmax < <(awk '/use buffers/ { split($0, a, "on port "); split(a[2], b, ":"); dir = b[1] }
	/buffer [0-9]+: mem/ { m = $NF; sub(/.*maxsize:/, "", m); m += 0; if (dir == 0 && m > i) i = m; if (dir == 1 && m > o) o = m }
	END { print i + 0, o + 0 }' /results/framesize-log.txt)
drops=$(grep -cE 'does not fit|cut to' /results/framesize-log.txt)
echo "client exit $rc, $n buffers; camera streamed [$got]; converter buffers: camera side $inmax bytes, client side $outmax bytes; $drops frames dropped or cut"
rm -f $D/framesize-debug.conf
P systemctl --user daemon-reload
P systemctl --user restart pipewire wireplumber
sleep 3
[ "$got" = "MJPG 2592x1944 15" ] && [ "$n" -ge 30 ] && [ "$inmax" -gt 0 ] && [ "$outmax" -ge "$inmax" ] && [ "$drops" = 0 ]
row framesize-copy-holds-the-largest-frame $? "image/jpeg client through the converter's copy: client side $outmax bytes against the camera's $inmax (MJPG 2592x1944: two bytes a pixel 10077696); $n of 30 buffers; $drops dropped or cut; camera streamed [$got]"
