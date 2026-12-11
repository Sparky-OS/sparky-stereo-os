#!/bin/bash
# Diagnosis (row 682, continuation 8): the camera node's properties that decide what PipeWire does when it goes idle
# (node.pause-on-idle, node.suspend-on-idle, session.suspend-timeout-seconds), its factory and its converter.
. /kit/uvc-gadget-guest/rows/common.sh
state never >/dev/null
P pw-dump 2>/dev/null | python3 -c '
import json, sys
for o in json.load(sys.stdin):
    p = (o.get("info") or {}).get("props") or {}
    if "api.v4l2.path" in p and o.get("type", "").endswith("Node"):
        keep = {k: v for k, v in p.items() if any(w in k for w in ("pause", "suspend", "factory", "converter", "adapt", "driver", "node.name"))}
        print(o["id"], json.dumps(keep, sort_keys=True))
'
