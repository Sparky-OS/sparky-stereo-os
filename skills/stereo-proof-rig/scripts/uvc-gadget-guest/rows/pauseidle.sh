#!/bin/bash
# Probe (row 682, continuation 8): the camera node made with node.pause-on-idle = true by a WirePlumber rule in the person's
# configuration (WirePlumber's name-node.lua makes V4L2 nodes with false), for the rows after it in the same boot: with it,
# PipeWire sends Pause to the node when its last program goes, and the adapter passes Pause to its follower (stream off).
. /kit/uvc-gadget-guest/rows/common.sh
# the person's folders are made as the person: a ~/.config made by root (mkdir -p as root, then a chown of the wireplumber
# folder only) left the Camera page's store unwritable, and every state that saves a mode lost it (continuation 9)
C=/home/person/.config/wireplumber/wireplumber.conf.d
P mkdir -p $C
P tee $C/90-rig-pause-on-idle.conf >/dev/null <<'CONF'
monitor.v4l2.rules = [
  {
    matches = [ { node.name = "~v4l2_input.*" } ]
    actions = { update-props = { node.pause-on-idle = true } }
  }
]
CONF
P systemctl --user restart wireplumber
sleep 3
bash "$K/guest/gadget.sh" unplug >/dev/null; bash "$K/guest/gadget.sh" plug >/dev/null
waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"node.pause-on-idle\": true')\" ]"
P pw-dump 2>/dev/null | grep -F '"node.pause-on-idle"' | sort | uniq -c
P pw-dump 2>/dev/null | grep -qF '"node.pause-on-idle": true'
row pauseidle-rule $? "the camera node made with node.pause-on-idle = true by a rule"
