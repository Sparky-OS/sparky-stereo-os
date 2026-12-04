#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Daniel Ramos (Capitain Jack)
# SPDX-License-Identifier: GPL-2.0-or-later
"""locate.py SCREEN TEMPLATE [X0 Y0 X1 Y1]: where an icon is in a screenshot (queue row 602). Plasma's tray orders its entries by
their translated names, so an entry's place changes with the language and with the entries around it; the rig finds it
instead of assuming it. Normalized cross-correlation of grey levels over the region (default: the panel, y 1028 to 1068):
a dimmed icon (drawn at a lower opacity over the panel) is a linear change of the same picture and matches as well.
Prints "X,Y SCORE" (the centre of the best match); exit 1 when the best score is under 0.7 (nothing like the icon there)."""
import sys

import numpy as np
from PIL import Image

screen = np.asarray(Image.open(sys.argv[1]).convert("L"), dtype=float)
tpl = np.asarray(Image.open(sys.argv[2]).convert("L"), dtype=float)
x0, y0, x1, y1 = (int(v) for v in sys.argv[3:7]) if len(sys.argv) >= 7 else (1200, 1028, 1920, 1068)
region = screen[y0:y1, x0:x1]
h, w = tpl.shape
t = tpl - tpl.mean()
tn = np.sqrt((t * t).sum())
best = (-2.0, 0, 0)
for y in range(region.shape[0] - h + 1):
    for x in range(region.shape[1] - w + 1):
        p = region[y:y + h, x:x + w]
        p = p - p.mean()
        pn = np.sqrt((p * p).sum())
        if pn == 0 or tn == 0:
            continue
        score = float((p * t).sum() / (pn * tn))
        if score > best[0]:
            best = (score, x, y)
score, x, y = best
print(f"{x0 + x + w // 2},{y0 + y + h // 2} {score:.3f}")
sys.exit(0 if score >= 0.7 else 1)
