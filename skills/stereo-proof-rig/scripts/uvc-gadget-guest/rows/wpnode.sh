#!/bin/bash
# Diagnosis: how WirePlumber made (or did not make) the camera's node, with the Camera page 0.1.5's script.
. /kit/uvc-gadget-guest/guest/lib.sh
sleep 5
echo "== the camera's devices and nodes"; P wpctl status 2>&1 | sed -n '/^Video/,/^Settings/p'
echo "== the package's WirePlumber files"; dpkg -L sparky-stereo-camera | grep -i wireplumber; cat /usr/share/wireplumber/wireplumber.conf.d/60-sparky-stereo-camera.conf 2>/dev/null
echo "== WirePlumber's log"; journalctl --no-pager -o cat _UID=1000 | grep -v RTKit | grep -iE 'wireplumber|wp-|lua|v4l2|adapter|convert|camera|error|fail' | tail -n 40
