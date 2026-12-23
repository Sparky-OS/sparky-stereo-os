#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""blackcheck.py ROW BURST CAPTURE: in every kept frame of a burst (ppm, both eyes, from CROP_Y=700), the clear column (alpha 0)
of a --glass window's preview at rest in CAPTURE: its mean colour in each eye. A black or a wallpaper-coloured one is a frame
that showed neither the picture nor the tooltip behind it. FAIL when a frame's column is darker than 60 in every channel."""
import glob, os, sys, json
import numpy as np
from PIL import Image
row, burst, cap = sys.argv[1:4]; Y = int(os.environ.get("CROP_Y", "700"))
t = [w for w in json.load(open(os.path.join(row, cap + "-windows.json")))["windows"] if w.get("tooltip") and not w.get("deleted")][-1]["fg"]
bad = 0; seen = []
for f in sorted(glob.glob(os.path.join(row, burst + "-*.ppm"))):
    a = np.asarray(Image.open(f).convert("RGB")).astype(float)
    m = []
    for e in (0, 1):
        x = e * 1920 + t[0] + 46 + (2 if e == 0 else -2) + 10; y = t[1] + 50 + 64 + 20 - Y
        m.append([round(v) for v in a[y:y + 30, x:x + 25].reshape(-1, 3).mean(0)])
    bad += any(max(c) < 60 for c in m); seen.append(m)
print(burst, seen)
print("VERDICT", "FAIL" if bad or not seen else "PASS", burst, len(seen), "frames,", bad, "with a dark clear column")
