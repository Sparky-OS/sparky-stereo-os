#!/bin/bash
# Row 682, continuation 9 (diagnosis): a camera state set right after a program ended, with the camera node suspended at
# once (node.suspend-on-idle): the state's line, the mode the camera holds before and after a program with no caps, what the
# program streamed, and the page unit's journal lines and the node's state over that time.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
state never
for st in yuyv720 mjpg720; do
	mark "dbg-$st-0"
	P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! fakesink >/dev/null 2>&1
	echo "program before the state: streamed [$(committed "dbg-$st-0")]; node $(cam_field state); holds [$(held)]"
	t0=$(date +%s.%N)
	state "$st"
	echo "after state $st: node $(cam_field state); holds [$(held)]"
	sleep 2
	echo "2 s later: node $(cam_field state); holds [$(held)]"
	mark "dbg-$st-1"
	P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! fakesink >/dev/null 2>&1
	echo "program after the state: streamed [$(committed "dbg-$st-1")]; probes $(probes "dbg-$st-1")"
	since "dbg-$st-1" | grep -E 'PROBE SET_CUR|COMMIT|STREAMON|STREAMOFF' | head -n 12 | sed 's/^/   feeder: /'
	echo "-- the page unit's journal since the state"
	P journalctl --user -u sparky-stereo-camera --since "@${t0%.*}" --no-pager -o short-precise 2>/dev/null | tail -n 30 | sed "s/^/   /"
done
