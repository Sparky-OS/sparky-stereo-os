#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""atspi-texts.py DUMP.json [--center LABEL [ROLE]]: the shown texts of an AT-SPI dump (atspi_dump.py), one per line,
each with its role and screen box; with --center, the centre "X,Y" of the first shown object named LABEL (a push
button unless ROLE names another role, such as "menu item")."""
import json
import sys

d = json.load(open(sys.argv[1]))
objects = [o for o in d["objects"] if o.get("showing")]
if len(sys.argv) > 3 and sys.argv[2] == "--center":
    args = sys.argv[3:]
    windows = None
    if "--window" in args:
        i = args.index("--window")
        windows = json.loads(open(args[i + 1]).read().strip().splitlines()[-1])["windows"] or []
        del args[i:i + 2]
    roles = (args[1],) if len(args) > 1 else ("push button", "button")
    frame = None
    for o in d["objects"]:
        if o.get("role") == "frame":
            frame = o.get("name")
        if o.get("showing") and o.get("role") in roles and o.get("name") == args[0] and o.get("box"):
            x, y, w, h = o["box"]
            if windows is not None:
                # the frame's window: KWin's client geometry is where the surface's (0,0) is on the screen
                match = [win for win in windows if win.get("caption") == frame]
                if not match:
                    sys.exit("no KWin window captioned %r" % frame)
                x += match[0]["cg"][0]
                y += match[0]["cg"][1]
            print("%d,%d" % (x + w // 2, y + h // 2))
            sys.exit(0)
    sys.exit("no shown object named %r" % args[0])
for o in objects:
    text = (o.get("name") or o.get("text") or "").strip()
    if text:
        print("%s\t%s\t%s" % (o.get("role"), text, o.get("box")))
