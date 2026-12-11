#!/bin/bash
# Probe (row 682, continuation 9): the camera node made with PipeWire's own node.suspend-on-idle = true by a WirePlumber
# rule in the person's configuration, for the rows after it in the same boot: PipeWire then suspends the node when it goes
# from running to idle (impl-node.c, node_update_state), and the video adapter's Suspend unconfigures its follower, as at
# WirePlumber's suspend five seconds later without it.
. /kit/uvc-gadget-guest/rows/common.sh
# the person's folders are made as the person: a ~/.config made by root (mkdir -p as root, then a chown of the wireplumber
# folder only) left the Camera page's store unwritable, and every state that saves a mode lost it (continuation 9)
C=/home/person/.config/wireplumber/wireplumber.conf.d
P mkdir -p $C
P tee $C/90-rig-suspend-on-idle.conf >/dev/null <<'CONF'
monitor.v4l2.rules = [
  {
    matches = [ { node.name = "~v4l2_input.*" } ]
    actions = { update-props = { node.suspend-on-idle = true } }
  }
]
CONF
P systemctl --user restart wireplumber
sleep 3
bash "$K/guest/gadget.sh" unplug >/dev/null; bash "$K/guest/gadget.sh" plug >/dev/null
waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"node.suspend-on-idle\": true')\" ]"
P pw-dump 2>/dev/null | grep -F '"node.suspend-on-idle"' | sort | uniq -c
P pw-dump 2>/dev/null | grep -qF '"node.suspend-on-idle": true'
row suspendidle-rule $? "the camera node made with node.suspend-on-idle = true by a rule"
