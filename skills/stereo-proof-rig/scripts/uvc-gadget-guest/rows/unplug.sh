#!/bin/bash
# Row 682 on the real driver: the camera unplugged while a raw-only program streams from it (through the converter when the
# camera node is made through PipeWire's adapter). The program ends (no hang), PipeWire and WirePlumber stay up with the same
# processes, the kernel and the session log no crash, and after a plug-in the camera is back and streams to a new program.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
state never
pw0=$(pgrep -u person -x pipewire | head -n1); wp0=$(pgrep -u person -x wireplumber | head -n1)
start=$(date -u '+%F %T')
P timeout 60 gst-launch-1.0 pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" ! video/x-raw ! fakesink >/tmp/unplug-client.txt 2>&1 &
client=$!
sleep 5
bash "$K/guest/gadget.sh" unplug >/dev/null
t0=$(date +%s)
waitfor 30 sh -c "! kill -0 $client 2>/dev/null"
ended=$?
wait "$client" 2>/dev/null; rc=$?
t1=$(date +%s)
pw1=$(pgrep -u person -x pipewire | head -n1); wp1=$(pgrep -u person -x wireplumber | head -n1)
[ "$ended" = 0 ] && [ -n "$pw1" ] && [ "$pw0" = "$pw1" ] && [ "$wp0" = "$wp1" ]
row unplug-while-streaming $? "the program ended $((t1 - t0)) s after the unplug with $rc ($(grep -E 'ERROR|error' /tmp/unplug-client.txt | head -n1 | cut -c1-120)); PipeWire $pw0 -> $pw1, WirePlumber $wp0 -> $wp1"
crashes=$(journalctl --no-pager -o cat --since "$start UTC" | grep -ciE 'segfault|core dumped|SIGSEGV|SIGABRT')
[ "$crashes" = 0 ]
row unplug-no-crash $? "crash lines in the journal since the stream began: $crashes"
bash "$K/guest/gadget.sh" plug >/dev/null
H=$(hostnode)
waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"api.v4l2.path\": \"$H\"')\" ]"
CAM=$(cam_field node.name)
for i in $(seq 1 20); do [ "$(held)" = "MJPG 2592x1944 15" ] && break; sleep 1; done
mark unplug-again
P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=20 ! video/x-raw ! fakesink >/dev/null 2>&1
rc=$?
got=$(committed unplug-again)
[ "$rc" = 0 ] && [ "$got" = "MJPG 2592x1944 15" ]
row unplug-plugged-again $? "after the plug-in a raw-only program ended with $rc; the camera streamed [$got]"
