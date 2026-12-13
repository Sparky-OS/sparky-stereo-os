#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# levels.py PAIR.png SPEC.json: for each named rectangle of the left eye (x0,y0,x1,y1, output pixels), the horizontal
# shift of the whole rectangle that makes the right eye equal the left eye (searched from -16 to +16 px in steps of
# 0.125 px with linear interpolation, the residual mean absolute difference beside the residual at shift 0), and for
# rectangles marked "scene" the spread of a block match inside it. Levels are given as the project's level tables give
# them: left minus right, positive in front of the screen (popped), negative behind it (sunk), 0 at the screen.
import json, sys
import numpy as np
from PIL import Image

pair = np.asarray(Image.open(sys.argv[1]).convert("L")).astype(np.float32)
spec = json.load(open(sys.argv[2]))
w = pair.shape[1] // 2
L, R = pair[:, :w], pair[:, w:]

def shifted(img, y0, y1, x0, x1, s):
    # img sampled at x + s (linear), rows y0..y1
    xs = np.arange(x0, x1) + s
    i = np.floor(xs).astype(int); f = xs - i
    i = np.clip(i, 0, img.shape[1] - 2)
    return img[y0:y1, i] * (1 - f) + img[y0:y1, i + 1] * f

out = {}
for name, r in spec.items():
    x0, y0, x1, y1 = r["rect"]
    a = L[y0:y1, x0:x1]
    best = None
    for s in np.arange(-16, 16.0001, 0.125):
        b = shifted(R, y0, y1, x0, x1, s)
        e = float(np.abs(a - b).mean())
        if best is None or e < best[1]:
            best = (float(s), e)
    zero = float(np.abs(a - R[y0:y1, x0:x1]).mean())
    # right eye sampled at x + s equals the left eye: the right picture is s px to the right; left minus right = -s
    level = -best[0]
    item = {"rect": r["rect"], "level_px": round(level, 3), "residual": round(best[1], 2), "residual_at_0": round(zero, 2),
            "texture": round(float(a.std()), 1)}
    if r.get("scene"):
        # block match inside: 11x11 blocks on a 6 px grid, integer search then parabola
        B, S, M = 5, 6, 60; ds = []
        for cy in range(y0 + B, y1 - B, S):
            for cx in range(x0 + B + M, x1 - B - M, S):
                blk = L[cy - B:cy + B + 1, cx - B:cx + B + 1]; sd = blk.std()
                if sd < 6: continue
                bn = (blk - blk.mean()) / sd; sc = []
                for d in range(-M, M + 1):
                    c = R[cy - B:cy + B + 1, cx - B + d:cx + B + 1 + d]; cs = c.std()
                    sc.append(-1.0 if cs < 1e-3 else float(((c - c.mean()) / cs * bn).mean()))
                sc = np.array(sc); k = int(sc.argmax())
                if sc[k] < 0.9 or k in (0, len(sc) - 1): continue
                far = np.concatenate([sc[:max(0, k - 2)], sc[k + 3:]])
                if far.size and far.max() > sc[k] - 0.03: continue
                den = sc[k - 1] - 2 * sc[k] + sc[k + 1]
                d = k - M + (0.5 * (sc[k - 1] - sc[k + 1]) / den if den else 0.0)
                ds.append(-d)
        if ds:
            ds = np.array(ds)
            item["scene_blocks"] = int(len(ds))
            item["scene_level_px"] = {"p2": round(float(np.percentile(ds, 2)), 2), "median": round(float(np.median(ds)), 2), "p98": round(float(np.percentile(ds, 98)), 2)}
            item["scene_share_within_half_px_of_screen"] = round(float((np.abs(ds) <= 0.5).mean()), 3)
    out[name] = item
print(json.dumps(out, indent=1))
