#!/bin/bash
# Row 682, continuation 9 (measurement): the person's PipeWire restarted with its node log at info level (pw.node:3, each
# node's state change "(NAME-ID) running -> idle" with the journal's time), for the rows after it in the same boot; the camera
# plugged in again. rows/idlegaps.sh reads the camera node's idle times afterwards and takes the setting away.
. /kit/uvc-gadget-guest/rows/common.sh
D=/home/person/.config/systemd/user/pipewire.service.d
P mkdir -p $D
printf '[Service]\nEnvironment=PIPEWIRE_DEBUG=pw.node:3,pw.link:3\n' | P tee $D/idle-log.conf >/dev/null
# and the Camera page's WirePlumber hook at info level (its "idle with no link ... the camera is suspended")
W=/home/person/.config/systemd/user/wireplumber.service.d
P mkdir -p $W
printf '[Service]\nEnvironment=WIREPLUMBER_DEBUG=s-monitors-v4l2:3,s-node:3\n' | P tee $W/idle-log.conf >/dev/null
P systemctl --user daemon-reload
P systemctl --user restart pipewire wireplumber
sleep 3
bash "$K/guest/gadget.sh" unplug >/dev/null; bash "$K/guest/gadget.sh" plug >/dev/null
H=$(hostnode)
for _ in $(seq 1 40); do [ -n "$(cam_field node.name)" ] && break; sleep 0.5; done
date -u +%s.%N >/results/idlelog.start
echo "pw.node at info level since $(date -u +%T); camera $(cam_field node.name)"
row idlelog 0 "the node log is on"
