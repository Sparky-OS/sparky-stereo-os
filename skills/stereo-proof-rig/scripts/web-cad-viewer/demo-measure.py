#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# demo-measure.py ROWDIR: measures the anaglyph demonstration's own canvas pictures (demo-left, demo-right: each eye
# alone; demo-copy: the channel copy; demo-dubois: Dubois's matrices in linear light; demo-2d: one camera).
# 1. The channel copy: its red is the left eye's red and its green and blue are the right eye's, pixel for pixel.
# 2. Dubois: the picture against the same matrices applied here to the two eyes (sRGB decoded and encoded).
# 3. The shift: the two white marker squares (the model's nearest and farthest points) found in each eye alone and in the
#    anaglyph's channels (red for the left eye, green for the right), right minus left, against the page's prediction.
import json, sys
import numpy as np
from PIL import Image
D = sys.argv[1]
def img(n): return np.asarray(Image.open("%s/%s.png" % (D, n)).convert("RGB")).astype(np.float64)
Lf, Rf, C, Du = img("demo-left"), img("demo-right"), img("demo-copy"), img("demo-dubois")
info = json.loads(json.load(open("%s/info-dubois.json" % D)))
out = {"page": info}
out["copy_red_equals_left_red_px"] = int((C[..., 0] == Lf[..., 0]).sum()); out["pixels"] = int(C[..., 0].size)
out["copy_green_blue_equal_right_px"] = int(((C[..., 1] == Rf[..., 1]) & (C[..., 2] == Rf[..., 2])).sum())
def dec(c):
    c = c / 255.0; return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
def enc(c):
    c = np.clip(c, 0, 1); return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055) * 255
AL = np.array([[0.456, 0.500, 0.176], [-0.040, -0.038, -0.016], [-0.015, -0.021, -0.005]])
AR = np.array([[-0.043, -0.088, -0.002], [0.378, 0.734, -0.018], [-0.072, -0.113, 1.226]])
pred = enc(dec(Lf) @ AL.T + dec(Rf) @ AR.T)
diff = np.abs(pred - Du)
# the axis gizmo is drawn after the combine in its own colours: leave its corner out of the formula check
H, W = Du.shape[:2]; mask = np.ones((H, W), bool); mask[H - 115:H - 5, W - 115:W - 5] = False
out["dubois_vs_formula"] = {"max_abs": round(float(diff[mask].max()), 2), "mean_abs": round(float(diff[mask].mean()), 3),
                            "share_within_1_level": round(float((diff[mask] <= 1.0).mean()), 4)}
out["gizmo_corner_same_in_left_and_anaglyph"] = int((np.abs(C[H - 115:H - 5, W - 115:W - 5] - Lf[H - 115:H - 5, W - 115:W - 5]).max(axis=2) == 0).sum())
def blobs(mask2, near, far):
    ys, xs = np.nonzero(mask2); pts = np.stack([xs + 0.5, ys + 0.5], 1)
    res = {}
    for name, p in (("near", near), ("far", far)):
        sel = np.linalg.norm(pts - np.array(p), axis=1) < 25
        res[name] = (float(pts[sel, 0].mean()), float(pts[sel, 1].mean()), int(sel.sum())) if sel.any() else None
    return res
near, far = info["nearMarkerPx"], info["farMarkerPx"]
white = lambda a: (a[..., 0] > 240) & (a[..., 1] > 240) & (a[..., 2] > 240)
eyes = {"left": blobs(white(Lf), near, far), "right": blobs(white(Rf), near, far)}
ana = {}
for nm, A in (("copy", C), ("dubois", Du)):
    ana[nm] = {"left_from_red": blobs(A[..., 0] > 240, near, far), "right_from_green": blobs(A[..., 1] > 240, near, far)}
def shift(l, r, k): return round(r[k][0] - l[k][0], 3) if l.get(k) and r.get(k) else None
out["eyes_alone"] = {k: {"left": eyes["left"][k], "right": eyes["right"][k], "shift_right_minus_left": shift(eyes["left"], eyes["right"], k),
                          "vertical": round(eyes["right"][k][1] - eyes["left"][k][1], 3)} for k in ("near", "far")}
for nm in ana:
    out["anaglyph_" + nm] = {k: {"shift_right_minus_left": shift(ana[nm]["left_from_red"], ana[nm]["right_from_green"], k)} for k in ("near", "far")}
out["predicted"] = {"near": round(info["predictedNearMarker"], 3), "far": round(info["predictedFarMarker"], 3),
                    "budget": {"popped_px": info["poppedPx"], "sunk_px": info["sunkPx"]}}
print(json.dumps(out, indent=1))
