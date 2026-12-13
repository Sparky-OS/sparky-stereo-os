#!/usr/bin/env python3
# bg-overlay.py PAIR.png...: the matrix's three-bg page (make-pages.py) in a full side by side capture: the four corner
# panels of the orthographic overlay compared pixel for pixel between the eyes (0 differing expected: a 2D item over the
# scene), and the drawn background's disparity, right minus left in output pixels (the sunk limit expected), by the rig's
# block matcher (eyes.py) over the canvas with the boxes and the panels left out. One JSON line per capture. Row 1207.
import json, os, subprocess, sys
import numpy as np
from PIL import Image
EYES = os.environ.get("EYES", os.path.join(os.path.dirname(os.path.abspath(__file__)), "eyes.py"))
COLOURS = [(1, 1, 0), (0, 1, 1), (1, 0, 1), (0, 1, 0)]
for path in sys.argv[1:]:
    a = np.asarray(Image.open(path).convert("RGB")).astype(int)
    w = a.shape[1] // 2
    L, R = a[:, :w], a[:, w:]
    wrap = (np.abs(L[..., 0] - 255) < 6) & (np.abs(L[..., 1] - 128) < 6) & (L[..., 2] < 6)
    ys, xs = np.nonzero(wrap)
    x0, y0, x1, y1 = xs.min() + 6, ys.min() + 6, xs.max() - 5, ys.max() - 5
    out = {"capture": path, "canvas": [int(x0), int(y0), int(x1), int(y1)]}
    panels = []
    for px, py in [(-330, 165), (330, 165), (-330, -165), (330, -165)]:
        cx, cy = x0 + 400 + px, y0 + 225 - py
        panels.append([cx - 44, cy - 34, cx + 44, cy + 34])
    d = np.abs(L - R).max(axis=2) > 8
    out["overlay_pixels_differing"] = [int(d[p[1]:p[3], p[0]:p[2]].sum()) for p in panels]
    skips = [",".join(map(str, p)) for p in panels]
    for c in COLOURS:
        for eye in (L, R):
            m = np.ones(eye.shape[:2], bool)
            for k in range(3):
                m &= (eye[..., k] > 200) if c[k] else (eye[..., k] < 60)
            m[:y0] = False; m[y1:] = False; m[:, :x0] = False; m[:, x1:] = False
            yy, xx = np.nonzero(m)
            if len(xx):
                skips.append("%d,%d,%d,%d" % (xx.min() - 14, yy.min() - 14, xx.max() + 14, yy.max() + 14))
    args = [sys.executable, "-I", EYES, path, "%d,%d,%d,%d" % (x0, y0, x1, y1)]
    for s in skips:
        args += ["--skip", s]
    j = path + ".bg.json"
    subprocess.run(args + ["--json", j], check=True, stdout=subprocess.DEVNULL)
    r = json.load(open(j))
    out["background"] = {k: r.get(k) for k in ("matched", "disparity_p2", "disparity_median", "disparity_p98", "disparity_p1", "disparity_p99", "vertical_median") if k in r}
    if not out["background"]:
        out["background"] = {k: v for k, v in r.items() if not isinstance(v, list)}
    print(json.dumps(out))
