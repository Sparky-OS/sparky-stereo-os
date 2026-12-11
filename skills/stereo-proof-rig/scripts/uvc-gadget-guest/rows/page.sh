#!/bin/bash
# Row 682 on the real driver: the Camera page's line while a program holds the camera (the page's engine, kcm-probe, as System
# Settings loads it): which program, at which mode, and why that is not the camera's mode. Needs rows/probes.sh first.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
KP=/var/lib/rig/probes/kcm-probe
QTP=/var/lib/rig/probes/qt-probe
PLUGIN=$(dpkg -L sparky-stereo-camera | grep 'kcm_sparkystereo_camera.so$')
[ -x "$KP" ] || { gap page "kcm-probe not built"; exit 0; }
KCM() { P env QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$KP" "$PLUGIN" "$@" 2>>/tmp/kcm-probe.err; }
one() { # one LABEL STATE WANT KIND: the page's line while a program of that kind holds the camera
	local label=$1 st=$2 want=$3 kind=$4 pid out
	state "$st" >/tmp/state.txt; sed "s/^/  /" /tmp/state.txt
	mark "page-$label"
	case $kind in
	pw-none) P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=600 ! fakesink >/dev/null 2>&1 & ;;
	pw-own) P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=600 ! "video/x-raw,format=YUY2,width=640,height=480,framerate=30/1" ! fakesink >/dev/null 2>&1 & ;;
	pw-raw) P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=600 ! video/x-raw ! fakesink >/dev/null 2>&1 & ;;
	qt-own) P env QT_QPA_PLATFORM=offscreen QT_PROBE_HOLD_MS=15000 timeout 30 "$QTP" "$H" YUYV:640x480 >/dev/null 2>&1 & ;;
	esac
	pid=$!
	# the page is read once the program streams (the camera's STREAMON after the mark), not after a fixed time: on a loaded
	# station the Qt probe had opened the camera but not yet set its own mode 4 s after its start (continuation 8's rerun)
	sleep 2
	waitfor 20 sh -c "sed -n '/^FEEDER MARK page-$label\$/,\$p' $FEEDLOG | grep -q STREAMON" || echo "  page-$label: no STREAMON within 22 s"
	sleep 1
	out=$(KCM uses wait=3000 inuse)
	kill "$pid" 2>/dev/null
	endprog gst-launch-1.0 qt-probe
	wait "$pid" 2>/dev/null
	sleep 1
	echo "$out" | grep '^inuse' | grep -qF -- "$want"
	row "page-$label" $? "$(echo "$out" | grep '^inuse' | cut -c1-400)"
}
one none never "at Motion-JPEG 2592×1944 at 15 frames a second." pw-none
one own yuyv720 "the program asked for a mode of its own." pw-own
# a raw-only program: with PipeWire's converter (a camera node made through the adapter, continuation 7) it gets the session's
# Motion-JPEG decoded and the page says so; without it, it takes a raw mode of the camera's and the page says why
if [ -n "$(pwjson | grep -F '"video.adapt.converter"')" ]; then
	one raw never "decoded for it into uncompressed video." pw-raw
else
	one raw never "the program takes only uncompressed video." pw-raw
fi
one direct never "the program opened the camera itself and set this mode." qt-own
state never >/dev/null
out=$(KCM wait=3000 inuse)
echo "$out" | grep -q '^inuse \[\]'
row page-nothing-when-free $? "$(echo "$out" | grep '^inuse')"
