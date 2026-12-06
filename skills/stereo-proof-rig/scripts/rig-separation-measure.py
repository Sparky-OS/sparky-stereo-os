#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""rig-separation-measure.py ROW [DESKTOP_EYE_WIDTH]: one separation at two transmission sizes, measured on the pictures the receiver kept
(taken-T-frame-L-R.ppm: the presented picture, fitted to the panel). In each eye (a half of the picture) the green bar's
centre is the green-weighted mean column over the rows where it stands; the separation is the left eye's centre minus the
right eye's, in panel pixels, converted to the desktop's pixels by DESKTOP_EYE_WIDTH over the panel eye's width. Each
picture is put in its phase by the receiver's take time (receiver-frames.log) against the row's marks (sep-marks.txt):
1920x1080 before 'set' less 0.5 s, 960x540 from 'set' + 1.5 s to 'automatic', 1920x1080 from 'automatic' + 1.5 s."""
import glob, json, os, re, statistics, sys
import numpy as np
row = sys.argv[1]; desk = float(sys.argv[2]) if len(sys.argv) > 2 else 960.0
marks = dict((l.split()[0], float(l.split()[1])) for l in open(os.path.join(row, "sep-marks.txt")))
times = {}
for l in open(os.path.join(row, "receiver-frames.log")):
    p = l.split()
    if len(p) >= 4:
        times[int(p[0])] = int(p[3]) / 1e9
def read_ppm(f):
    d = open(f, "rb").read(); m = re.match(rb"P6\s+(\d+)\s+(\d+)\s+255\s", d)
    w, h = int(m.group(1)), int(m.group(2)); return np.frombuffer(d[m.end():], np.uint8).reshape(h, w, 3)
def centre(eye):
    e = eye.astype(np.float64); weight = np.clip(e[..., 1] - np.maximum(e[..., 0], e[..., 2]) - 60, 0, None)
    rows = np.where(weight.sum(axis=1) > 0)[0]
    if len(rows) < 20:
        return None, 0
    band = weight[rows]; cols = np.arange(eye.shape[1])
    return float((band * cols).sum() / band.sum()), int(len(rows))
phases = {"1920x1080 before": [], "960x540": [], "1920x1080 after": []}; pictures = []
for f in sorted(glob.glob(os.path.join(row, "taken-*-frame-*.ppm")), key=lambda f: int(re.search(r"taken-(\d+)", f).group(1))):
    t = int(re.search(r"taken-(\d+)", f).group(1)); at = times.get(t)
    if at is None:
        continue
    if at < marks["set"] - 0.5: ph = "1920x1080 before"
    elif marks["set"] + 1.5 <= at < marks["automatic"]: ph = "960x540"
    elif at >= marks["automatic"] + 1.5: ph = "1920x1080 after"
    else: ph = None
    a = read_ppm(f); half = a.shape[1] // 2
    cl, nl = centre(a[:, :half]); cr, nr = centre(a[:, half:])
    rec = {"taken": t, "time": round(at, 3), "phase": ph, "size": [a.shape[1], a.shape[0]], "left": cl, "right": cr, "rows": [nl, nr]}
    if cl is not None and cr is not None:
        rec["panelPx"] = round(cl - cr, 3); rec["desktopPx"] = round((cl - cr) * desk / half, 3)
        if ph: phases[ph].append(rec["desktopPx"])
    pictures.append(rec)
summary = {k: {"pictures": len(v), "medianDesktopPx": round(statistics.median(v), 3) if v else None,
               "min": min(v) if v else None, "max": max(v) if v else None} for k, v in phases.items()}
print(json.dumps({"row": os.path.basename(row), "marks": marks, "summary": summary, "pictures": pictures}))
