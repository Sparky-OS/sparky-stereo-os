#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# summarize.py ROWS_DIR CACHE_DIR (row 635, the first video wallpapers): measures every capture of rows.sh's rows inside the rig image and writes
# ROWS_DIR/summary.json: per capture the clip's frame and offset in each eye (measure.py), the disparity, the window's
# disparity (window_depth.py), and for the 2D control the pixels that differ between the two default desktops.
import json, os, subprocess, sys
import numpy as np
from PIL import Image

rows, cache = sys.argv[1], sys.argv[2]
here = os.path.dirname(os.path.abspath(__file__))
clips = {"particles": "/usr/share/wallpapers/stereo-wallpapers/particles-sbs.mkv",
         "waves": "/usr/share/wallpapers/stereo-wallpapers/waves-sbs.mkv"}
regions = {"desktop": "40,1000,120,1800", "desktop-window": "40,280,120,1800", "lock": "320,1040,40,1880"}
summary = {}
for row in sorted(os.listdir(rows)):
    d = os.path.join(rows, row)
    if not os.path.isdir(d) or row.startswith("control"):
        continue
    clip = next((c for c in clips if row.startswith(c) or row.endswith(c)), None)
    out = summary.setdefault(row, {})
    for f in sorted(os.listdir(d)):
        if not f.endswith(".png") or not (f.startswith("desktop-") or f.startswith("lock-")) or f == "desktop-Virtual-0.png":
            continue
        kind = "desktop-window" if f == "desktop-window.png" else f.split("-")[0]
        eyes = 2 if Image.open(os.path.join(d, f)).size[0] == 3840 else 1
        r = subprocess.run([sys.executable, "-I", os.path.join(here, "measure.py"), clips[clip], cache, os.path.join(d, f),
                            str(eyes), regions[kind]], capture_output=True, text=True)
        if r.returncode != 0:
            out[f] = {"error": r.stderr.strip().splitlines()[-1:]}
            continue
        m = json.loads(r.stdout)
        row_out = {"eyes": eyes, "capture": m["capture"]}
        if eyes == 2:
            row_out.update(disparity_px=m["disparity_px"], same_frame=m["same_frame"],
                           left=[m["eyes"]["left"][0][k] for k in ("frame", "offset_px", "ncc", "offset_left_half", "offset_right_half")],
                           right=[m["eyes"]["right"][0][k] for k in ("frame", "offset_px", "ncc", "offset_left_half", "offset_right_half")])
        else:
            row_out.update({e["source_eye"]: [e["frame"], e["offset_px"], e["ncc"]] for e in m["eyes"]["2d"]},
                           squeezed_pair_ncc=m["eyes"]["2d_squeezed_pair_best_ncc"])
        if f == "desktop-window.png":
            w = json.loads(subprocess.run([sys.executable, "-I", os.path.join(here, "window_depth.py"), os.path.join(d, f)],
                                          capture_output=True, text=True, check=True).stdout)
            row_out["window_disparity_px"] = w["disparity_px"]
        out[f] = row_out
# the 2D control: the default desktop with and without the package, same output, same time after login
a = np.asarray(Image.open(os.path.join(rows, "control-2d-published", "desktop-6s.png")).convert("RGB")).astype(np.int16)
b = np.asarray(Image.open(os.path.join(rows, "control-2d-with-package", "desktop-6s.png")).convert("RGB")).astype(np.int16)
diff = np.abs(a - b).max(axis=2) > 0
ys, xs = np.nonzero(diff)
summary["control-2d"] = {"size": [a.shape[1], a.shape[0]], "differing_pixels": int(diff.sum()),
                         "differing_box": [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())] if diff.any() else None,
                         "differing_above_panel": int(diff[:1000].sum())}
text = json.dumps(summary, indent=1)
open(os.path.join(rows, "summary.json"), "w").write(text + "\n")
print(text)
