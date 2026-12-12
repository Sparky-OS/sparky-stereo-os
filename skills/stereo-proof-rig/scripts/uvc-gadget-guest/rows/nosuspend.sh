#!/bin/bash
# Probe (row 682, continuation 12): the control of the effect step's crash. The Camera page 0.1.8's hook makes a camera through
# the video adapter with node.suspend-on-idle = true unless a rule says otherwise ("A rule's own value is kept"); this rule
# says false, for the rows after it in the same boot, so the camera node is not suspended when its last client pauses, and
# a frame held downstream at that moment keeps its buffer (rows/memptrhold.sh). A measurement, never a setting the edition
# ships: the camera's stop with its last program is that suspend (continuation 10).
. /kit/uvc-gadget-guest/rows/common.sh
C=/home/person/.config/wireplumber/wireplumber.conf.d
P mkdir -p $C
P tee $C/90-rig-no-suspend-on-idle.conf >/dev/null <<'CONF'
monitor.v4l2.rules = [
  {
    matches = [ { node.name = "~v4l2_input.*" } ]
    actions = { update-props = { node.suspend-on-idle = false } }
  }
]
CONF
P systemctl --user restart wireplumber
sleep 3
bash "$K/guest/gadget.sh" unplug >/dev/null; bash "$K/guest/gadget.sh" plug >/dev/null
waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"node.suspend-on-idle\": false')\" ]"
P pw-dump 2>/dev/null | grep -F '"node.suspend-on-idle"' | sort | uniq -c
P pw-dump 2>/dev/null | grep -qF '"node.suspend-on-idle": false'
row nosuspend-rule $? "the camera node made with node.suspend-on-idle = false by a rule"
