#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# seam_raw.py SCRIPT [OUT.json]  (row 635, the first video wallpapers): the loop's seam before encoding. Loads the author's make-*.py as a module
# (its main() runs only as a program), renders frames 0, 1, 249, 250, 358 and 359 with its own frame(), and measures the
# mean absolute step of the seam (359 to 0) against ordinary steps (0 to 1, 249 to 250, 358 to 359), and frame 360
# against frame 0 (the script's claim: frame N == frame 0).
import importlib.util, json, sys
import numpy as np

spec = importlib.util.spec_from_file_location("wallpaper", sys.argv[1])
m = importlib.util.module_from_spec(spec)
sys.argv = [sys.argv[0]] + sys.argv[2:3]  # the module reads sys.argv only in main()
spec.loader.exec_module(m)
n = getattr(m, "NF", None) or getattr(m, "N_FRAMES")
f = {i: m.frame(i).astype(np.int16) for i in (0, 1, 249, 250, n - 2, n - 1, n)}
step = lambda a, b: round(float(np.abs(f[b] - f[a]).mean()), 4)
out = {"script": sys.argv[1].rsplit("/", 1)[-1] if len(sys.argv) < 2 else spec.origin.rsplit("/", 1)[-1], "frames": n,
       "seam_last_to_first": step(n - 1, 0), "step_0_1": step(0, 1), "step_249_250": step(249, 250),
       "step_last2_last": step(n - 2, n - 1), "frame_N_equals_frame_0_max_abs": int(np.abs(f[n] - f[0]).max())}
text = json.dumps(out, indent=1)
print(text)
if len(sys.argv) > 1:
    open(sys.argv[1], "w").write(text + "\n")
