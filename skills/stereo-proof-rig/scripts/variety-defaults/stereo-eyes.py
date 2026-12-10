#!/usr/bin/env python3
"""stereo-eyes.py CAPTURE.png SCREEN_W: where each eye's bar is in a ScreenShot2 capture.

A capture twice the screen's width holds both eyes, left eye first; one the screen's width is one picture. For each
picture the centre of the columns whose middle rows are mostly red, green or blue (the row's bars) is printed, so the
line says which eye shows which eye's bar and where."""
import sys
import numpy as np
from PIL import Image

px = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(int)
sw = int(sys.argv[2])
h, w, _ = px.shape
mid = px[h // 4 : 3 * h // 4]
parts = [("left eye", mid[:, :sw]), ("right eye", mid[:, sw : 2 * sw])] if w >= 2 * sw else [("one picture", mid)]
out = ["capture %dx%d" % (w, h)]
for name, part in parts:
    r, g, b = part[..., 0], part[..., 1], part[..., 2]
    found = []
    for colour, mask in (("red", (r > 170) & (g < 90) & (b < 90)), ("green", (g > 150) & (r < 90) & (b < 90)),
                         ("blue", (b > 170) & (r < 90) & (g < 90))):
        cols = np.where(mask.mean(axis=0) > 0.8)[0]
        if len(cols):
            found.append("%s %d..%d" % (colour, cols.min(), cols.max()))
    out.append("%s: %s" % (name, ", ".join(found) or "no bar"))
print("; ".join(out))
