#!/bin/bash
. /kit/uvc-gadget-guest/guest/lib.sh
sleep 8
echo "== wireplumber.conf v4l2 lines"; grep -n -iE 'v4l2|libcamera|monitor\.' /usr/share/wireplumber/wireplumber.conf | head -60
ls /usr/share/wireplumber/wireplumber.conf.d/ /etc/wireplumber/wireplumber.conf.d/ 2>&1
echo "== the full log of uid 1000"; journalctl --no-pager -o short-monotonic _UID=1000 2>/dev/null | grep -v RTKit | tail -n 60
echo "== wpctl status"; P wpctl status 2>&1 | head -40
echo "== the spa v4l2 plugin"; ls /usr/lib/x86_64-linux-gnu/spa-0.2/v4l2/
