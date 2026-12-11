#!/bin/bash
# The real-driver camera rig (row 682): what the person's session sees of the camera (WirePlumber's V4L2 monitor, the nodes,
# the device's permissions, the units' logs). A diagnosis row, run when a row finds no camera node.
. /kit/uvc-gadget-guest/guest/lib.sh
H=$(hostnode)
echo "== device $H"; ls -l /dev/video* ; id person; getfacl -p "$H" 2>/dev/null
udevadm info -q property -n "$H" | grep -E 'ID_V4L|ID_PATH|ID_MODEL|DEVNAME|ID_SERIAL|TAGS|CURRENT_TAGS'
echo "== wpctl status"; P wpctl status 2>&1 | sed -n '/Video/,$p' | head -30
echo "== video nodes and devices in pw-dump"
P pw-dump 2>/dev/null | python3 -c "
import json,sys
for o in json.load(sys.stdin):
    p=((o.get('info') or {}).get('props') or {})
    if 'v4l2' in json.dumps(p) or p.get('media.class','').startswith('Video'):
        print(o['id'], o['type'].split(':')[-1], p.get('media.class'), p.get('node.name') or p.get('device.name'), p.get('api.v4l2.path'), (o.get('info') or {}).get('state'))"
echo "== the user units"; P systemctl --user --no-pager status wireplumber pipewire sparky-stereo-camera 2>&1 | grep -E 'Active|Loaded' 
echo "== wireplumber log"; journalctl --no-pager -o cat _UID=1000 2>/dev/null | grep -iE 'v4l2|video|camera|monitor|error|warn|libcamera' | tail -n 40
echo "== sparky-stereo-camera list"; P sparky-stereo-camera list 2>&1 | head -c 2000; echo
