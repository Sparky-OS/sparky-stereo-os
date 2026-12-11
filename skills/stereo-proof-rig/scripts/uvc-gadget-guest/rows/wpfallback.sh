#!/bin/bash
# Row 682, continuation 7: the Camera page's WirePlumber hook cannot take a camera away. (1) The hook's script is missing (as
# a damaged install would leave it): WirePlumber starts its V4L2 monitor anyway and makes the camera as it does without the
# package (no converter), and a program streams from it. (2) The converter's plugin is missing: the hook cannot make the
# adapter, WirePlumber's own hook makes the camera, the reason is on the node, and the Camera page says it (English and
# German). Each case ends with the files put back and the session restarted.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
SCRIPT=/usr/share/wireplumber/scripts/sparky-stereo-camera/create-node.lua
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
mv "$CONV" "$CONV.away"
restart
props=$(node_props)
P timeout 40 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=600 ! video/x-raw ! fakesink >/dev/null 2>&1 &
pid=$!
sleep 4
en=$(P env QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$KP" "$PLUGIN" uses wait=3000 inuse 2>/dev/null | grep '^inuse' | cut -c1-500)
de=$(P env LC_ALL=C.UTF-8 LANGUAGE=de QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$KP" "$PLUGIN" uses wait=3000 inuse 2>/dev/null | grep '^inuse' | cut -c1-500)
kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
[ -n "$CAM" ] && echo "$props" | grep -q 'error=[^N]' && echo "$en" | grep -qF "did not start"
row wpfallback-converter-missing $? "camera [$CAM] ($props); the page: $en"
echo "$de" | grep -qF "nicht gestartet"
row wpfallback-converter-missing-de $? "$de"
mv "$CONV.away" "$CONV"
restart
props=$(node_props)
echo "$props" | grep -q 'converter=video.convert.ffmpeg'
row wpfallback-restored $? "with the files back: $props"
