#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""entries.py OUT: the task entries of the bottom panel on each output, from rest-screen0.png and rest-screen1.png.

The panel is the bottom PANEL_H logical pixels of the output (scale 1); its empty background is one colour, so the
columns where the strip differs from that colour are the entries' icons. Prints {"0": [[x, y], ...], "1": [...]} in global
logical coordinates (Virtual-1 lies right of Virtual-0, at x = W). A capture twice as wide as the output is a stereo one:
its left half is the left eye.
"""
import json, os, sys
import numpy as np
from PIL import Image

out = sys.argv[1]
PANEL_H = 48
result = {}
offset = 0
for scr in ("0", "1"):
    a = np.asarray(Image.open("%s/rest-screen%s.png" % (out, scr)).convert("RGB")).astype(int)
    info = json.load(open("%s/rest-screen%s.json" % (out, scr)))
    h, w = a.shape[:2]
    eye_w = w // 2 if w == 2 * int(os.environ.get("W", "1920")) else w
    strip = a[h - PANEL_H + 6:h - 6, :eye_w]
    bg = np.median(strip.reshape(-1, 3), axis=0)
    diff = (np.abs(strip - bg).max(axis=2) > 24).sum(axis=0)
    cols = np.where(diff > 3)[0]
    runs = []
    for c in cols:
        if runs and c - runs[-1][1] <= 6:
            runs[-1][1] = c
        else:
            runs.append([c, c])
    runs = [r for r in runs if r[1] - r[0] >= 10]
    result[scr] = [[int(offset + (r[0] + r[1]) // 2), int(h - PANEL_H // 2)] for r in runs]
    result["eye_w_" + scr] = int(eye_w)
    offset += eye_w
print(json.dumps(result))
