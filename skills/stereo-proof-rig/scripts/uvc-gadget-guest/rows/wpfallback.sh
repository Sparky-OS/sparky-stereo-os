#!/bin/bash
# Row 682, continuation 7: the Camera page's WirePlumber hook cannot take a camera away. (1) The hook's script is missing (as
# a damaged install would leave it): WirePlumber starts its V4L2 monitor anyway and makes the camera as it does without the
# package (no converter), and a program streams from it. (2) The converter is missing: the video plugin is replaced by one
# built without FFmpeg (the row's stage's PipeWire +stereo3d4, as Debian's), so the adapter is there and video.convert.ffmpeg
# is not; the hook cannot make the camera through it, WirePlumber's own hook makes the camera, the reason is on the node, a
# raw-only program streams, and the Camera page says it (English and German). Removing the whole plugin is not this case:
# it holds the adapter every program's video stream is made with (module-adapter), so no program could stream at all.
# Each case ends with the files put back and the session restarted. German is asked with the guest's de_DE.UTF-8 locale
# (guest-build.sh makes it): under C.UTF-8 KLocalizedString kept English although LANGUAGE=de was set.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
SCRIPT=/usr/share/wireplumber/scripts/monitors/sparky-stereo-camera/create-node.lua
CONV=$(dpkg -L libspa-0.2-modules | grep '/videoconvert/libspa-videoconvert.so$' | head -n1)
KP=/var/lib/rig/probes/kcm-probe
PLUGIN=$(dpkg -L sparky-stereo-camera | grep 'kcm_sparkystereo_camera.so$')
restart() { P systemctl --user restart pipewire wireplumber; sleep 3; bash "$K/guest/gadget.sh" unplug >/dev/null; bash "$K/guest/gadget.sh" plug >/dev/null; H=$(hostnode); waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"api.v4l2.path\": \"$H\"')\" ]"; CAM=$(cam_field node.name); sleep 3; }
node_props() { pwjson | python3 -c "
import json,sys
for o in json.load(sys.stdin):
    p=((o.get('info') or {}).get('props') or {})
    if o.get('type','').endswith('Node') and p.get('api.v4l2.path')=='$H':
        print('converter=%s error=%s library=%s' % (p.get('video.adapt.converter'), p.get('sparky.camera.converter.error'), p.get('library.name')))
        break"; }
[ -e "$SCRIPT" ] || { gap wpfallback "the package's WirePlumber script is not installed ($SCRIPT): this set has no hook"; exit 0; }

echo "== (0) as installed: WirePlumber runs and the hook makes the camera"
H=$(hostnode)
active=$(P systemctl --user is-active wireplumber 2>&1)
circle=$(journalctl --no-pager -o cat _UID=1000 | grep -c 'circular before/after')
props=$(node_props)
[ "$active" = active ] && [ "$circle" = 0 ] && echo "$props" | grep -q 'converter=video.convert.ffmpeg'
row wpfallback-installed $? "WirePlumber $active, $circle start(s) stopped by a component circle; camera node: $props"

echo "== (1) the hook's script missing"
mv "$SCRIPT" "$SCRIPT.away"
restart
props=$(node_props)
mark wpf-script
P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=20 ! fakesink >/dev/null 2>&1
rc=$?
log=$(journalctl --no-pager -o cat _UID=1000 --since "-60s" | grep -iE 'sparky-stereo-camera|create-node' | tail -n2 | tr '\n' ' ' | cut -c1-200)
[ -n "$CAM" ] && [ "$rc" = 0 ] && echo "$props" | grep -q 'converter=None'
row wpfallback-script-missing $? "camera [$CAM] made without the hook ($props); a program streamed [$(committed wpf-script)] with $rc; WirePlumber said: $log"
mv "$SCRIPT.away" "$SCRIPT"

echo "== (2) the converter missing"
OLDDEB=$(ls /sets/stage/libspa-0.2-modules_1.6.12-1+stereo3d4+lc1_amd64.deb 2>/dev/null | head -n1)
if [ -z "$OLDDEB" ]; then
	gap wpfallback-converter-missing "no PipeWire +stereo3d4 in /sets/stage to take a plugin built without FFmpeg from"
else
	cp -p "$CONV" /tmp/videoconvert.keep
	dpkg-deb --fsys-tarfile "$OLDDEB" | tar -xO ".$CONV" >"$CONV"
	echo "plugin in place: $(ldd "$CONV" | grep -c libavcodec) libavcodec link(s), $(grep -c 'video.convert.ffmpeg' "$CONV") mention(s) of video.convert.ffmpeg"
	restart
	props=$(node_props)
	mark wpf-conv
	P timeout 40 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=600 ! video/x-raw ! fakesink >/dev/null 2>&1 &
	pid=$!
	sleep 4
	en=$(P env QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$KP" "$PLUGIN" uses wait=3000 inuse 2>/dev/null | grep '^inuse' | cut -c1-500)
	de=$(P env LANGUAGE=de LANG=de_DE.UTF-8 LC_ALL=de_DE.UTF-8 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$KP" "$PLUGIN" uses wait=3000 inuse 2>/dev/null | grep '^inuse' | cut -c1-500)
	got=$(committed wpf-conv)
	kill "$pid" 2>/dev/null; endprog gst-launch-1.0; wait "$pid" 2>/dev/null
	log=$(journalctl --no-pager -o cat _UID=1000 --since "-60s" | grep -F 'could not be made' | tail -n1 | cut -c1-240)
	[ -n "$CAM" ] && echo "$props" | grep -q 'converter=None error=[^N]' && [ -n "$got" ] && echo "$en" | grep -qF "did not start"
	row wpfallback-converter-missing $? "camera [$CAM] ($props); a raw-only program streamed [$got]; the page: $en; WirePlumber's log: $log"
	echo "$de" | grep -qF "nicht gestartet"
	row wpfallback-converter-missing-de $? "$de"
	cp -p /tmp/videoconvert.keep "$CONV"
fi
restart
props=$(node_props)
echo "$props" | grep -q 'converter=video.convert.ffmpeg'
row wpfallback-restored $? "with the files back: $props"
