#!/usr/bin/env python3
"""Row 820: the WebGPU triangle as the compositor shows it. From ROWDIR/screen.png and the page's own screen position
(results.jsonl, env: mozInnerScreenX/Y), counts the red and blue pixels inside the canvas's 256x256 place on the screen
and reads its centre and a corner. Usage: check-screen.py ROWDIR..."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

for d in map(Path, sys.argv[1:]):
    env = {}
    for line in (d / "results.jsonl").read_text().splitlines():
        x = json.loads(line)
        if x["k"] == "env":
            env = x["v"]
    sx, sy, dpr = env["screen"]
    r = env["canvasRect"]
    x0, y0 = round((sx + r["x"]) * dpr), round((sy + r["y"]) * dpr)
    im = np.array(Image.open(d / "screen.png").convert("RGB")).astype(int)
    a = im[y0:y0 + 256, x0:x0 + 256]
    red = int(((a[..., 0] > 250) & (a[..., 1] < 5) & (a[..., 2] < 5)).sum())
    blue = int(((a[..., 2] > 250) & (a[..., 0] < 5) & (a[..., 1] < 5)).sum())
    print(json.dumps({"row": d.name, "screen": list(im.shape[1::-1]), "canvasAt": [x0, y0], "centre": a[128, 128].tolist(),
                      "corner": a[4, 4].tolist(), "red": red, "blue": blue, "pass": red + blue == 65536 and abs(red - 20972) < 300}))
