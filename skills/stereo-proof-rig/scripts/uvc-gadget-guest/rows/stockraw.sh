#!/bin/bash
# Row 682, continuation 7: a camera node made by WirePlumber's own hook (the package's hook script moved away) on this set's
# PipeWire: what a raw-only program and a program with no caps negotiate, with GStreamer's caps and PipeWire's link log.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
SCRIPT=/usr/share/wireplumber/scripts/monitors/sparky-stereo-camera/create-node.lua
[ -e "$SCRIPT" ] && mv "$SCRIPT" "$SCRIPT.away"
P systemctl --user restart pipewire wireplumber; sleep 3
bash "$K/guest/gadget.sh" unplug >/dev/null; bash "$K/guest/gadget.sh" plug >/dev/null
H=$(hostnode); waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"api.v4l2.path\": \"$H\"')\" ]"; CAM=$(cam_field node.name); sleep 3
echo "camera [$CAM] held [$(held)]"
for st in never yuyv720; do
	state "$st" >/dev/null
	mark sr-$st
	P timeout 20 gst-launch-1.0 -v pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=20 ! video/x-raw ! fakesink >/tmp/sr.txt 2>&1
	rc=$?
	echo "-- $st raw-only: rc $rc, committed [$(committed sr-$st)]"
	grep -E 'caps = |ERROR|error|not-negotiated' /tmp/sr.txt | head -n 4 | cut -c1-220
	mark sn-$st
	P timeout 20 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=20 ! fakesink >/dev/null 2>&1
	echo "-- $st no caps: rc $?, committed [$(committed sn-$st)]"
done
P pw-cli enum-params "$(cam_field id 2>/dev/null || echo 0)" EnumFormat 2>/dev/null | grep -cE 'Object: size' | sed 's/^/EnumFormat objects: /'
[ -e "$SCRIPT.away" ] && mv "$SCRIPT.away" "$SCRIPT"
