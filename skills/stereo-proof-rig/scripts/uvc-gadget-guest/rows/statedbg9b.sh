#!/bin/bash
# Row 682, continuation 9 (diagnosis 2): the steps of `state yuyv720` one by one, right after a program ended with the
# camera node suspended at once: the page's mode command's answer, the store before and after, the mode the device holds.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
ST=/home/person/.config/sparky-stereo-camera/cameras.ini
state never
for delay in 0 6; do
	P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! fakesink >/dev/null 2>&1
	sleep "$delay"
	echo "== delay $delay s: node $(cam_field state); holds [$(held)]"
	rm -f "$ST"
	CLI mode "$CAM" YUYV 1280x720 10; echo "mode command: $?"
	echo "store right after:"; sed 's/^/   /' "$ST" 2>&1 | head -n 8
	echo "holds [$(held)]"
	sleep 1
	echo "store 1 s later:"; sed 's/^/   /' "$ST" 2>&1 | head -n 8
	echo "holds [$(held)]; node $(cam_field state)"
	P journalctl --user -u sparky-stereo-camera --since "-12s" --no-pager -o short-precise 2>/dev/null | tail -n 8 | sed 's/^/   unit: /'
	state never >/dev/null
done
