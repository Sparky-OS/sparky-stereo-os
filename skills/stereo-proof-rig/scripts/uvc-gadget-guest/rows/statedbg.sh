#!/bin/bash
# Row 682, continuation 7: what `state yuyv720` meets right after a program streamed (the page row's order): the camera node's
# state each half second after the program ends, the page's mode command and its answer, and the mode the camera holds.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
state never
P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=600 ! fakesink >/dev/null 2>&1 &
pid=$!
sleep 4
kill "$pid"; endprog gst-launch-1.0; wait "$pid" 2>/dev/null
s=""; for i in $(seq 1 30); do s="$s $(cam_field state)"; sleep 0.5; done
echo "node states after the program ended (0.5 s apart):$s"
rm -f /home/person/.config/sparky-stereo-camera/cameras.ini
CLI mode "$CAM" YUYV 1280x720 10; echo "mode command: $?"
cat /home/person/.config/sparky-stereo-camera/cameras.ini 2>&1 | head -n 12
state yuyv720
echo "after state yuyv720: holds [$(held)]"
