#!/usr/bin/env python3
# cmprows.py ROW_A ROW_B [GLOB]: the captures two rows have in common (GLOB, default hover-*.png), compared pixel for
# pixel: per capture the number of differing pixels, per screen half for a 3D capture (both eyes side by side).
# VERDICT PASS when every common capture has 0 differing pixels.
# A capture that differs says where, so that a blinking text cursor of some window (one column, a line of text high)
# is told from a difference in the preview: read the place against the windows list before the FAIL is believed.
import glob
import os
import sys

import numpy as np
from PIL import Image

a, b = sys.argv[1], sys.argv[2]
pattern = sys.argv[3] if len(sys.argv) > 3 else "hover-*.png"
names = sorted(os.path.basename(p) for p in glob.glob(os.path.join(a, pattern)))
total = 0
compared = 0
for name in names:
    pb = os.path.join(b, name)
    if not os.path.exists(pb):
        continue
    x = np.asarray(Image.open(os.path.join(a, name)).convert("RGB")).astype(int)
    y = np.asarray(Image.open(pb).convert("RGB")).astype(int)
    compared += 1
    if x.shape != y.shape:
        print(name, "sizes differ", x.shape, y.shape)
        total += 1
        continue
    d = np.abs(x - y).max(axis=-1) > 0
    halves = ""
    if x.shape[1] == 2 * 1920:
        halves = " left %d right %d" % (d[:, :1920].sum(), d[:, 1920:].sum())
    where = ""
    if d.any():
        ys, xs = np.nonzero(d)
        where = "; all inside x %d to %d, y %d to %d (in the half)" % (
            (xs % 1920).min(), (xs % 1920).max(), ys.min(), ys.max()) if x.shape[1] == 2 * 1920 else "; all inside x %d to %d, y %d to %d" % (
            xs.min(), xs.max(), ys.min(), ys.max())
    print(name, "differing px", int(d.sum()), halves + where)
    total += int(d.sum())
print("VERDICT", "PASS" if compared and total == 0 else "FAIL", f"{compared} captures compared, {total} differing px")
sys.exit(0 if compared and total == 0 else 1)
