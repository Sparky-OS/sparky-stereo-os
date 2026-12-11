#!/bin/bash
# Row 682, continuation 7: what the Camera page reads of a camera's users (its links in pw-dump) while a program streams, on a
# camera node made through PipeWire's adapter: the camera node's id, every link's output and input node, and the page's line.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
state never >/dev/null
P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=600 ! fakesink >/dev/null 2>&1 &
pid=$!
sleep 5
pwjson >/results/pagelinks-dump.json
python3 - <<'PY'
import json
d=json.load(open('/results/pagelinks-dump.json'))
for o in d:
    t=o.get('type',''); i=o.get('info') or {}; p=i.get('props') or {}
    if t.endswith('Node') and p.get('media.class','').startswith('Video'):
        print('node', o['id'], p.get('media.class'), p.get('node.name'), i.get('state'))
    if t.endswith('Link'):
        print('link', o['id'], 'out node', i.get('output-node-id'), 'port', i.get('output-port-id'), '-> in node', i.get('input-node-id'), 'port', i.get('input-port-id'), i.get('state'))
PY
KP=/var/lib/rig/probes/kcm-probe
PLUGIN=$(dpkg -L sparky-stereo-camera | grep 'kcm_sparkystereo_camera.so$')
[ -x "$KP" ] && P env QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$KP" "$PLUGIN" uses wait=3000 inuse 2>&1 | tail -n 5 | cut -c1-300
P sparky-stereo-camera list 2>&1 | head -n 20 | cut -c1-200
kill "$pid" 2>/dev/null; endprog gst-launch-1.0; wait "$pid" 2>/dev/null
exit 0
