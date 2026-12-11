#!/bin/bash
# Row 682, continuation 7: does a camera node rest after its last program? For each kind of program (no caps, raw-only) and
# for the node made through the adapter and the one WirePlumber makes itself: the node's state, its links, and who has the
# device open, every 2 s for 40 s after the program ended.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
SCRIPT=/usr/share/wireplumber/scripts/monitors/sparky-stereo-camera/create-node.lua
watch_node() {
	local id s=""; id=$(cam_field id)
	for i in $(seq 1 20); do
		links=$(pwjson | python3 -c "
import json,sys
print(sum(1 for o in json.load(sys.stdin) if o.get('type','').endswith('Link') and (o.get('info') or {}).get('output-node-id')==$id))")
		s="$s $(cam_field state)/$links/$(fuser "$H" 2>/dev/null | wc -w)"; sleep 2
	done
	echo "  state/links/openers every 2 s:$s"
}
run() { # run LABEL CAPS...
	local label=$1; shift
	state never >/dev/null
	P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=600 ! "$@" ! fakesink >/dev/null 2>&1 &
	local pid=$!
	sleep 4; kill "$pid"; endprog gst-launch-1.0; wait "$pid" 2>/dev/null
	echo "-- $label ($(pwjson | grep -c '"video.adapt.converter"') adapter props)"
	watch_node
}
run adapter-nocaps identity
run adapter-raw video/x-raw
mv "$SCRIPT" "$SCRIPT.away"
P systemctl --user restart pipewire wireplumber; sleep 3
bash "$K/guest/gadget.sh" unplug >/dev/null; bash "$K/guest/gadget.sh" plug >/dev/null
H=$(hostnode); waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"api.v4l2.path\": \"$H\"')\" ]"; CAM=$(cam_field node.name); sleep 3
run stock-nocaps identity
mv "$SCRIPT.away" "$SCRIPT"
