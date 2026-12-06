#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# window_depth.py SHOT.png [OUT.json]  (row 635, the first video wallpapers): the test window's place in each eye of a side-by-side capture, found by
# its magenta field (window.qml), and the window's disparity (right eye's left edge - left eye's; positive: behind).
import json, sys
import numpy as np
from PIL import Image

img = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.int16)
w = img.shape[1] // 2
out = {"shot": sys.argv[1].rsplit("/", 1)[-1]}
for i, eye in enumerate(("left", "right")):
    e = img[:, i * w:(i + 1) * w]
    m = (e[:, :, 0] > 230) & (e[:, :, 1] < 30) & (e[:, :, 2] > 230)
    ys, xs = np.nonzero(m)
    out[eye] = {"pixels": int(m.sum()), "x0": int(xs.min()), "x1": int(xs.max()), "y0": int(ys.min()), "y1": int(ys.max())}
out["disparity_px"] = out["right"]["x0"] - out["left"]["x0"]
out["disparity_right_edge_px"] = out["right"]["x1"] - out["left"]["x1"]
text = json.dumps(out, indent=1)
print(text)
if len(sys.argv) > 2:
    open(sys.argv[2], "w").write(text + "\n")
