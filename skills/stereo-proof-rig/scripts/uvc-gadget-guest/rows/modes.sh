#!/bin/bash
# Row 682 on the real driver: in each camera state (never set, YUYV 1280x720 at 10, MJPG 1280x720 at 30), as the unit leaves it
# at plug-in: does the device keep the mode across opens, what does PipeWire's node offer first, and what does each kind of
# program that asks for no mode stream? The streamed mode is the feeder's COMMIT (what uvcvideo committed with the device).
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
first_enum() { # the camera node's first EnumFormat entry, enumerated now (pw-cli enum-params): "MJPG 2592x1944 15"
	# (pw-dump's params are the list cached when the node was made, before the unit set the camera's mode)
	mkdir -p /results/clients
	P pw-cli enum-params "$(cam_field id)" EnumFormat 2>&1 | tee "/results/clients/enum-$(date +%s).txt" | python3 -c "
import re,sys
t=sys.stdin.read()
objs=t.split('Object: size')
if len(objs) < 2: print('none'); sys.exit()
o=objs[1]
sub=re.search(r'MediaSubtype:([A-Za-z0-9_]+)', o); fmt=re.search(r'VideoFormat:([A-Za-z0-9_]+)', o); size=re.search(r'Rectangle ([0-9]+)x([0-9]+)', o)
rate=re.search(r'framerate.*?Fraction ([0-9]+)/([0-9]+)', o, re.S)
name={'mjpg':'MJPG','h264':'H264'}.get(sub.group(1) if sub else '') or {'YUY2':'YUYV'}.get(fmt.group(1) if fmt else '', fmt.group(1) if fmt else '?')
print('%s %sx%s %g' % (name, size.group(1) if size else '?', size.group(2) if size else '?', int(rate.group(1))/int(rate.group(2)) if rate else 0))"
}
QTP=/var/lib/rig/probes/qt-probe
run_kind() { # run_kind KIND: one program of that kind on the camera, asking for no mode (about 2 s of frames)
	case $1 in
	pipewiresrc) P timeout 20 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! fakesink ;;
	pipewiresrc-raw) P timeout 20 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! video/x-raw ! fakesink ;;
	v4l2) v4l2-grab "$H" 10 /tmp ;;
	qt) P env QT_QPA_PLATFORM=offscreen timeout 25 "$QTP" "$H" ;;
	esac >/tmp/kind-$1.txt 2>&1
}
for s in $STATES; do
	echo "== state $s"
	state "$s"
	w=$(want_of "$s")
	# the device keeps the session's mode across a close and a new open (the unit closed it; this is a fresh open)
	got=$(held)
	[ "$got" = "$w" ]; row "$s-held" $? "the device holds [$got], the session's mode [$w]"
	# the node's list as PipeWire keeps it (from the node's creation, the camera's plug-in default); a client's link enumerates
	# the port afresh, so what a client is offered shows in the rows below, not here
	gap "$s-node-list" "the node's first EnumFormat as PipeWire lists it: [$(first_enum)]"
	for k in v4l2 pipewiresrc qt pipewiresrc-raw; do
		[ "$k" = qt ] && [ ! -x "$QTP" ] && { gap "$s-$k" "qt-probe not built"; continue; }
		state "$s" >/dev/null
		mark "$s-$k"
		run_kind "$k"
		sleep 1
		mkdir -p /results/clients && cp "/tmp/kind-$k.txt" "/results/clients/$s-$k.txt"
		got=$(committed "$s-$k")
		if [ "$k" = pipewiresrc-raw ] && [ "${w%% *}" = MJPG ]; then
			gap "$s-$k" "streamed [$got]; the session's mode [$w] is compressed and this program takes only uncompressed video"
		else
			[ "$got" = "$w" ]; row "$s-$k" $? "streamed [$got], the session's mode [$w]; probes $(probes "$s-$k")"
		fi
	done
done
