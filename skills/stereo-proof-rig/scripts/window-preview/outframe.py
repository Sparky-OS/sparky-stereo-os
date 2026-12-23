#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""outframe.py ROWDIR: the 2D output's own picture (hover-s1-eE-output.ppm, from output-frame) judged like a capture.
It writes ROWDIR/outframe/ with each frame as hover-s1-eE.png beside a copy of that hover's KWin window list, runs
analyze.py there (one picture: a 2D capture), then compares each preview box of the output's picture with the same box
in the left and in the right eye of ScreenShot2's capture of that output (mean absolute difference per channel, 0..255)."""
import glob, json, os, shutil, subprocess, sys
import numpy as np
from PIL import Image

row = sys.argv[1]
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(row, "outframe")
os.makedirs(out, exist_ok=True)
for ppm in sorted(glob.glob(os.path.join(row, "hover-s1-e*-output.ppm"))):
    tag = os.path.basename(ppm)[:-len("-output.ppm")]
    Image.open(ppm).convert("RGB").save(os.path.join(out, tag + ".png"))
    shutil.copy(os.path.join(row, tag + "-windows.json"), os.path.join(out, tag + "-windows.json"))
subprocess.run([sys.executable, "-I", os.path.join(here, "analyze.py"), out], check=True, stdout=subprocess.DEVNULL)
frames = {a["capture"]: a for a in json.load(open(os.path.join(out, "analysis.json")))}
shots = {a["capture"]: a for a in json.load(open(os.path.join(row, "analysis.json")))}
for tag, a in sorted(frames.items()):
    pic = np.asarray(Image.open(os.path.join(out, tag + ".png")).convert("RGB")).astype(float)
    shot = np.asarray(Image.open(os.path.join(row, tag + ".png")).convert("RGB")).astype(float)
    W = pic.shape[1]
    eyes = [shot[:, :W], shot[:, W:]] if shot.shape[1] == 2 * W else [shot]
    print(tag, "output picture:", " | ".join("%d:%s aspect=%s bars=%s" % (i, p.get("verdict"), p["eyes"][0].get("aspect"), p["eyes"][0].get("bars"))
                                            for i, p in enumerate(a.get("previews", []))))
    for i, p in enumerate(a.get("previews", [])):
        x0, y0, x1, y1 = p["eyes"][0]["box"]
        d = [round(float(np.abs(pic[y0:y1, x0:x1] - e[y0:y1, x0:x1]).mean()), 2) for e in eyes]
        print("   preview %d box %s: against ScreenShot2's eyes %s" % (i, [x0, y0, x1, y1], d))
