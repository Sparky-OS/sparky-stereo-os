#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# boxes.py PAIR.png [MORE.png ...]: the engine matrix's four-box page (make-pages.py) in a full side by side capture:
# the canvas found inside its orange wrap (rgb 255,128,0) in the left eye, each box found by its colour (yellow, cyan,
# magenta, green: the boxes at 2, 5, 12 and 30 m) in each eye, its centroid's shift right eye minus left (negative in
# front of the screen) and vertical shift, and the pixels that differ between the eyes outside the canvas (the page
# around it: 0 expected). One JSON line per capture.
import json, sys
import numpy as np
from PIL import Image
COLOURS = {"2m yellow": (1, 1, 0), "5m cyan": (0, 1, 1), "12m magenta": (1, 0, 1), "30m green": (0, 1, 0)}
for path in sys.argv[1:]:
    a = np.asarray(Image.open(path).convert("RGB")).astype(int)
    w = a.shape[1] // 2
    L, R = a[:, :w], a[:, w:]
    wrap = (np.abs(L[..., 0] - 255) < 6) & (np.abs(L[..., 1] - 128) < 6) & (L[..., 2] < 6)
    out = {"capture": path}
    if not wrap.any():
        out["error"] = "no canvas wrap found"
        print(json.dumps(out)); continue
    ys, xs = np.nonzero(wrap)
    x0, y0, x1, y1 = xs.min() + 6, ys.min() + 6, xs.max() - 5, ys.max() - 5
    out["canvas"] = [int(x0), int(y0), int(x1), int(y1)]
    d = np.abs(L - R).max(axis=2) > 8
    page = d.copy(); page[y0 - 6:y1 + 6, x0 - 6:x1 + 6] = False
    out["page_pixels_differing"] = int(page.sum())
    boxes = {}
    for name, c in COLOURS.items():
        res = []
        for eye in (L, R):
            sub = eye[y0:y1, x0:x1]
            m = np.ones(sub.shape[:2], bool)
            for k in range(3):
                m &= (sub[..., k] > 200) if c[k] else (sub[..., k] < 60)
            yy, xx = np.nonzero(m)
            res.append((xx.mean(), yy.mean(), len(xx)) if len(xx) else None)
        if res[0] and res[1]:
            boxes[name] = {"right_minus_left_px": round(res[1][0] - res[0][0], 3), "vertical_px": round(res[1][1] - res[0][1], 3),
                           "pixels": [res[0][2], res[1][2]]}
        else:
            boxes[name] = None
    out["boxes"] = boxes
    print(json.dumps(out))
