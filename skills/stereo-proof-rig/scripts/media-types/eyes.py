#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""eyes.py CAPTURE WINDOWS_JSON CLASS: the two eyes of a capture of a 3D screen (both eyes side by side, left first,
each the output's size) inside the frame of the window of resource class CLASS: the horizontal shift (-40..40 output
pixels) that best aligns the right eye on the left one, the mean difference at that shift and at zero, and the share
of pixels that differ between the eyes at zero shift (a pair differs, a flat window does not)."""
import json
import sys

import numpy as np
from PIL import Image

cap, wins, cls = sys.argv[1:4]
a = np.asarray(Image.open(cap).convert("RGB")).astype(np.int16)
half = a.shape[1] // 2
left, right = a[:, :half], a[:, half:]
win = [w for w in json.load(open(wins))["windows"] or [] if w.get("cls") == cls]
if not win:
    print(json.dumps({"window": None}))
    sys.exit(0)
x, y, w, h = (int(round(v)) for v in win[-1]["fg"])
sx = left.shape[1] / 1920.0
x0, y0 = max(0, int(x * sx)), max(0, int(y * sx))
x1, y1 = min(half, int((x + w) * sx)), min(a.shape[0], int((y + h) * sx))
L, R = left[y0:y1, x0:x1], right[y0:y1, x0:x1]
best = None
m = 40
for s in range(-m, m + 1):
    if L.shape[1] <= 2 * m:
        break
    d = float(np.abs(L[:, m:-m] - R[:, m + s:L.shape[1] - m + s]).mean())
    if best is None or d < best[1]:
        best = (s, d)
differ = float((np.abs(L - R).sum(axis=2) > 24).mean()) if L.size else None
print(json.dumps({"window": [x, y, w, h], "capture": list(a.shape[:2][::-1]), "eye_px": [x0, y0, x1, y1],
                  "best_shift": best[0] if best else None, "diff_at_best": round(best[1], 3) if best else None,
                  "diff_at_zero": round(float(np.abs(L - R).mean()), 3) if L.size else None,
                  "share_differing": round(differ, 4) if differ is not None else None}))
