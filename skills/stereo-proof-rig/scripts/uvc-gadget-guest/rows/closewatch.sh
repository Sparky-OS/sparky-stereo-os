#!/bin/bash
# Row 682 on the real driver: the Camera page's close watch before and after the camera is plugged in again. A program opens
# the camera itself, sets YUYV 640x480 at 30 and closes; 3 s later the device should hold the session's mode again. First on
# the camera as plugged in at the session's start (no replug), then after an unplug and a plug-in (the device node is new).
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
for i in $(seq 1 20); do [ "$(held)" = "MJPG 2592x1944 15" ] && break; sleep 1; done
echo "camera $CAM on $H, inode $(stat -c %i "$H"), holds [$(held)]"
for round in first-plug replugged; do
	if [ "$round" = replugged ]; then state never; echo "after the replug: inode $(stat -c %i "$H")"; fi
	mark "cw-$round"
	v4l2-grab "$H" 5 /tmp YUYV 640 480 30 >/tmp/cw-$round.txt 2>&1
	sleep 3
	got=$(held)
	[ "$got" = "MJPG 2592x1944 15" ]
	row "close-watch-$round" $? "a program opened the camera itself and set [$(committed "cw-$round")]; 3 s after it closed the device holds [$got]"
done
journalctl --no-pager -o cat _UID=1000 | grep -iE 'sparky-stereo-camera|released|set again|close' | tail -n 12
