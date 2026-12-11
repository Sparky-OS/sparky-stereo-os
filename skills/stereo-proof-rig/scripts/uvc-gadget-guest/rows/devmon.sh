#!/bin/bash
# What GStreamer's device monitor sees of the camera, as Kamoso asks it (row 682, continuation 7): Kamoso lists devices of
# class Video/Source whose caps meet video/x-raw (src/devicemanager.cpp); the camera node's properties and ports, then the
# monitor's devices with their caps, with that filter and without it, and the PipeWire device provider's debug log.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
state never
echo "== the camera's node: $(pwjson | python3 -c "
import json,sys
for o in json.load(sys.stdin):
    i=o.get('info') or {}; p=i.get('props') or {}
    if o.get('type','').endswith('Node') and p.get('api.v4l2.path')=='$H':
        print(o['id'], p.get('library.name'), p.get('video.adapt.converter'), i.get('state'))")"
cat >/tmp/devmon.py <<'PY'
import sys, gi
gi.require_version('Gst', '1.0')
from gi.repository import Gst
Gst.init(None)
for label, caps in (('Video/Source with video/x-raw (Kamoso)', Gst.Caps.new_empty_simple('video/x-raw')), ('Video/Source, any caps', None)):
    m = Gst.DeviceMonitor.new()
    m.add_filter('Video/Source', caps)
    m.start()
    devs = m.get_devices()
    m.stop()
    print('%s: %d device(s)' % (label, len(devs)))
    for d in devs:
        c = d.get_caps()
        print('  %s: %d caps structures' % (d.get_display_name(), c.get_size() if c else -1))
        for i in range(min(c.get_size() if c else 0, 8)):
            print('    ', c.get_structure(i).to_string()[:160])
PY
P env GST_DEBUG=pipewiredeviceprovider:5 timeout 30 python3 /tmp/devmon.py >/results/devmon.txt 2>/results/devmon-debug.txt
echo "exit $?"
cat /results/devmon.txt
echo "== provider debug lines: $(wc -l </results/devmon-debug.txt)"
grep -iE 'caps|format|param|port' /results/devmon-debug.txt | head -20 | cut -c1-220
echo "== the node's and its port's EnumFormat, as pw-cli enumerates them now"
nid=$(cam_field id)
pid=$(pwjson | python3 -c "
import json,sys
for o in json.load(sys.stdin):
    p=((o.get('info') or {}).get('props') or {})
    if o.get('type','').endswith('Port') and str(p.get('node.id'))=='$nid': print(o['id']); break")
P pw-cli enum-params "$nid" EnumFormat >/results/enum-node.txt 2>&1
P pw-cli enum-params "$pid" EnumFormat >/results/enum-port.txt 2>&1
for f in node port; do
	echo "$f: $(grep -c 'Object: size' /results/enum-$f.txt) objects; subtypes: $(grep -o 'MediaSubtype:[a-z0-9]*' /results/enum-$f.txt | sort | uniq -c | tr '\n' ' '); formats: $(grep -o 'VideoFormat:[A-Za-z0-9_]*' /results/enum-$f.txt | sort | uniq -c | tr '\n' ' ')"
done
