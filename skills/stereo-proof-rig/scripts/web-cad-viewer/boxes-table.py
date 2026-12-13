#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# boxes-table.py ROWDIR...: the four boxes' levels (right eye minus left, px) in each capture of a jump row, through the
# skill's boxes.py, one line per capture; "flat" when every box is at 0, "-" for a box not found.
import json, subprocess, sys, glob, os
BOXES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "boxes.py")
for row in sys.argv[1:]:
    print("==", os.path.basename(row.rstrip("/")))
    shots = {}
    for l in open(os.path.join(row, "shots.jsonl")):
        d = json.loads(l)
        if "name" in d:
            shots[d["name"]] = d.get("after")
    for name in shots:
        png = os.path.join(row, name + ".png")
        out = json.loads(subprocess.run([sys.executable, "-I", BOXES, png], capture_output=True, text=True).stdout)
        vals = []
        for k, v in out.get("boxes", {}).items():
            vals.append(v.get("right_minus_left_px") if isinstance(v, dict) else None)
        flat = all(v == 0 for v in vals if v is not None) and any(v is not None for v in vals)
        print("%-14s %-7s %s%s  page %s" % (name, "" if shots[name] is None else "%.3fs" % shots[name],
              " ".join("-" if v is None else "%+.2f" % v for v in vals), "  flat" if flat else "",
              out.get("page_pixels_differing")))
