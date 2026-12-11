#!/bin/bash
# Diagnosis: a pipewiresrc client with no caps on the camera, by node name and by serial, its own output kept.
. /kit/uvc-gadget-guest/rows/common.sh
state never
P pw-dump 2>/dev/null | python3 -c "
import json,sys
for o in json.load(sys.stdin):
    p=((o.get('info') or {}).get('props') or {})
    if p.get('media.class')=='Video/Source': print(o['id'], p.get('node.name'), p.get('object.serial'), p.get('node.description'))"
serial=$(P pw-dump 2>/dev/null | python3 -c "
import json,sys
for o in json.load(sys.stdin):
    p=((o.get('info') or {}).get('props') or {})
    if p.get('media.class')=='Video/Source': print(p.get('object.serial')); break")
for t in "$CAM" "$serial"; do
	mark "nocaps-$t"
	echo "== target $t"
	P env GST_DEBUG=pipewiresrc:4 timeout 20 gst-launch-1.0 pipewiresrc target-object="$t" num-buffers=30 ! fakesink 2>&1 | grep -vE 'RTKit|rtkit' | tail -n 25
	sleep 1
	echo "camera: $(committed "nocaps-$t")"
done
mkdir -p /results/clients
