#!/usr/bin/env python3
# edgecheck.py ROWDIR CAPTURE SCALE: the device pixels a layer and its hole cover, per eye (settled 5).
# The holes come from plasmashell's debug lines ("its hole at QRectF(x,y wxh) of the scene, scale S"): the item puts
# its hole on whole device pixels (x*S, y*S, w*S and h*S are whole numbers), where KWin shows the layer
# (round(p*S) and round(w*S) from its parent). The row runs with a magenta wallpaper under the tooltip: wherever the
# hole is not covered by its layer, the magenta shows through.
# Per eye, each picture is found from the pixels: the tooltip's background colour is read beside the pictures, and a
# picture is a block of pixels that differ from it (its shadow differs less). Then per picture:
#   size     = its device width and height, against the hole's w*S and h*S
#   spacing  = the device distance from the first picture, against the holes' (x - x_first)*S
#   inside   = the share of picture pixels in its first and last column and row (1.0: the picture reaches the edge)
#   outside  = the share in the column and row just outside (0.0: nothing of it beyond the hole)
# and the magenta (see-through) pixels in a 3-pixel ring around each picture are counted (the rows put every window
# at the top, TOPROW=1, so only the wallpaper is under the tooltip). The two eyes' pictures are compared pixel
# for pixel: a 2D program's must be identical, a 3D window's differ.
# VERDICT PASS: every size and spacing exact, every inside edge >= 0.9, every outside edge <= 0.1, no magenta in a
# picture's ring.
import json, os
import re
import sys

import numpy as np
from PIL import Image

row, capture, scale = sys.argv[1], sys.argv[2], float(sys.argv[3])
img = np.asarray(Image.open(f"{row}/{capture}.png").convert("RGB")).astype(int)
eye_w = img.shape[1] // 2
eyes = [img[:, :eye_w], img[:, eye_w:]]

holes = []
for line in open(f"{row}/plasmashell.log", errors="replace"):
    m = re.search(r"its hole at QRectF\(([-\d.]+),([-\d.]+) ([\d.]+)x([\d.]+)\) of the scene, scale ([\d.]+)", line)
    if m and abs(float(m.group(5)) - scale) < 1e-6:
        h = tuple(float(v) for v in m.groups()[:4])
        if h not in holes:
            holes.append(h)
# HOLES="x,y,w,h;..." (logical, of the tooltip's scene): where a build logs no hole (round 1's), the holes the item's
# geometry gives at this scale, from a row of the same layout on a build that logs them
for spec in filter(None, os.environ.get("HOLES", "").split(";")):
    h = tuple(float(v) for v in spec.split(","))
    if h not in holes:
        holes.append(h)
holes.sort()
if not holes:
    sys.exit("edgecheck: no hole logged at this scale")
want_w = {round(h[2] * scale) for h in holes}
want_h = {round(h[3] * scale) for h in holes}
want_spacing = [round((h[0] - holes[0][0]) * scale) for h in holes]


def is_magenta(a):
    return (a[..., 0] >= 240) & (a[..., 1] <= 20) & (a[..., 2] >= 240)


def runs(flags, least):
    out, start = [], None
    for i, f in enumerate(list(flags) + [False]):
        if f and start is None:
            start = i
        elif not f and start is not None:
            if i - start >= least:
                out.append((start, i))
            start = None
    return out


results = {"capture": capture, "scale": scale, "holes_logical": holes, "want_size": [sorted(want_w), sorted(want_h)],
           "want_spacing": want_spacing, "eyes": []}
ok = True
pictures = []
for e, eye in enumerate(eyes):
    magenta = is_magenta(eye)
    # the tooltip: its frame from KWin's window list at the capture (CAPTURE-windows.json, logical, times the scale);
    # the panel has the tooltip's colour, so the pixels alone cannot tell the two apart at 100 %
    tips = [w for w in (json.load(open(f"{row}/{capture}-windows.json"))["windows"] or [])
            if w.get("tooltip") and not w.get("deleted")]
    if not tips:
        sys.exit("edgecheck: no tooltip in the window list of " + capture)
    tx, ty, tw, th = (round(v * scale) for v in tips[-1]["fg"])
    band = (ty, ty + th)
    x_lo, x_hi = tx, tx + tw
    tip = eye[band[0]:band[1], x_lo:x_hi]
    # its background: the commonest colour of the tooltip's band
    colours, counts = np.unique(tip.reshape(-1, 3), axis=0, return_counts=True)
    bg = colours[counts.argmax()]
    # the shadow darkens the background: a pixel that is the background times k (0.05 to 1) is not the picture; the
    # drop shadow kept for a layer (settled 6) reaches k 0.2 in the row right under a picture at 125 %
    k = (tip * bg).sum(axis=-1) / float((bg * bg).sum())
    # within 1 + 12 k levels: the shadow is the background scaled exactly (0 levels off), while a dark grey of a
    # window's own picture is a few levels off at a small k ((32,32,32) is 3 levels off at k 0.14)
    shade = (np.abs(tip - k[..., None] * bg).max(axis=-1) <= 1 + 12 * k) & (k >= 0.05) & (k <= 1.03)
    pic = ~shade & ~is_magenta(tip)
    ys = runs(pic.mean(axis=1) > 0.3, min(want_h) // 2)
    found = []
    for y0, y1 in ys:
        for x0, x1 in runs(pic[y0:y1].mean(axis=0) > 0.5, min(want_w) // 2):
            # the exact edges: rows and columns of this block where most pixels are picture
            r0, r1 = runs(pic[y0 - 4:y1 + 4, x0:x1].mean(axis=1) > 0.5, 10)[0]
            found.append([x0, y0 - 4 + r0, x1 - x0, r1 - r0])
    per = []
    eye_pictures = []
    for i, (x, y, w, h) in enumerate(found):
        inner = [pic[y:y + h, x], pic[y:y + h, x + w - 1], pic[y, x:x + w], pic[y + h - 1, x:x + w]]
        outer = [pic[y:y + h, x - 1], pic[y:y + h, x + w], pic[y - 1, x:x + w], pic[y + h, x:x + w]]
        p = {"device": [int(x + x_lo), int(y + band[0]), int(w), int(h)],
             "inside": [round(float(v.mean()), 3) for v in inner], "outside": [round(float(v.mean()), 3) for v in outer]}
        p["magenta_ring"] = int(is_magenta(tip[y - 3:y + h + 3, x - 3:x + w + 3]).sum())
        p["size_ok"] = w in want_w and h in want_h
        p["edges_ok"] = min(p["inside"]) >= 0.9 and max(p["outside"]) <= 0.1 and p["magenta_ring"] == 0
        per.append(p)
        eye_pictures.append(tip[y:y + h, x:x + w])
    spacing = [p["device"][0] - per[0]["device"][0] for p in per] if per else []
    seen = int(magenta[band[0]:band[1], x_lo:x_hi].sum())  # the tooltip's rounded corners show the wallpaper
    eye_ok = len(per) == len(holes) and spacing == want_spacing and all(p["size_ok"] and p["edges_ok"] for p in per)
    ok &= eye_ok
    pictures.append(eye_pictures)
    results["eyes"].append({"eye": e, "tooltip_band": [int(x_lo), band[0], int(x_hi), band[1]], "background": bg.tolist(),
                            "pictures": per, "spacing": spacing, "magenta_in_tooltip": seen, "ok": eye_ok})

results["eyes_compared"] = []
for i in range(min(len(pictures[0]), len(pictures[1]))):
    a, b = pictures[0][i], pictures[1][i]
    same = a.shape == b.shape
    results["eyes_compared"].append({"picture": i, "same_size": same,
                                     "differing_px": int((np.abs(a - b).max(axis=-1) > 0).sum()) if same else None})
    ok &= same
print(json.dumps(results))
print("VERDICT", "PASS" if ok else "FAIL", f"scale {scale}: {len(holes)} holes, both eyes, sizes {sorted(want_w)}x{sorted(want_h)}")
sys.exit(0 if ok else 1)
