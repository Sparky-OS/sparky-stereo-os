#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""eyefit.py ROW [CAPTURE...]: whose picture is in each eye behind a see-through 3D window's preview (row 1309, continuation 4).
The test window wp1309-glass3d (wpclient --whole --glass) shows a known texture, moved by 24 pixels in the right view, its
lower half in four columns of alpha 0, 1/4, 1/2 and 3/4. Both views are made here as the client makes them, scaled to the
preview, and each eye's pixels in each column are fitted (least squares, the three channels together, with a constant for
each) by the eye's own view and the other eye's: pixel = c + own * V_own + other * V_other. A picture seen through itself
gives other = 0; one eye's picture under the other eye's gives own / other as the two lie over each other. The preview's
place is found by the fit itself (whole device pixels round where the log puts the layer), so no depth is assumed.
OPAQUE=1 judges the window without see-through parts (wp1309-whole) by one column. SCALE: the output's scale. BOUND: VERDICT PASS when |other| / own is at most this in every column of alpha 1/4, 1/2 and 3/4
of both eyes (0.03: +stereo3d28 gave 0.55, 0.24 and 0.055 in the right eye and at most 0.007 in the left, whose own view it was).
A column also fails when the window's picture is not there at all: its own view below FLOOR (0.15; the green rows gave 0.40 to
0.82) or a fit below FIT (R2 0.5; the green rows gave 0.87 to 1.00). Without these two an empty or grey preview passed, since
0 / 0 is "no other eye". eyefit-selftest.py ROW proves both on a green row: a grey capture and a capture with the left eye's
half copied over the right one must each give VERDICT FAIL."""
import glob, json, math, os, re, sys
import numpy as np
from PIL import Image

ROW = sys.argv[1]
TAGS = sys.argv[2:] or ["hover-s0-e1"]
SCALE, BOUND, W = float(os.environ.get("SCALE", "1")), float(os.environ.get("BOUND", "0.03")), 1920
FLOOR, FIT = float(os.environ.get("FLOOR", "0.15")), float(os.environ.get("FIT", "0.5"))
OPAQUE = os.environ.get("OPAQUE") == "1"
WW, WH, DISP = 640, 400, 24
dev = lambda v: int(math.floor(v * SCALE + 0.5))


def texture(shift):
    y, x = np.mgrid[0:WH, 0:WW].astype(np.uint64)
    m = np.uint64(0xffffffff)
    h = (((x + np.uint64(shift)) >> np.uint64(3)) * np.uint64(73856093) & m) ^ ((y >> np.uint64(3)) * np.uint64(19349663) & m)
    h ^= h >> np.uint64(13)
    h = h * np.uint64(0x5bd1e995) & m
    h ^= h >> np.uint64(15)
    return np.stack([(h >> np.uint64(s)) & np.uint64(255) for s in (16, 8, 0)], -1).astype(np.uint8)


ok, seen = True, 0
log = open(os.path.join(ROW, "plasmashell.log")).read()
sizes = [tuple(int(v) for v in m) for m in re.findall(r"the layer at QRect\((\d+),(\d+) (\d+)x(\d+)\)", log)]
place = next((p for p in sizes if abs(p[2] / p[3] - WW / WH) < 0.03), None)
if not place:
    print("VERDICT FAIL no layer of a 640x400 window in", ROW)
    sys.exit(1)
px, py, pw, ph = (dev(v) for v in place)
views = [np.asarray(Image.fromarray(texture(s)).resize((pw, ph), Image.BILINEAR)).astype(float) for s in (0, DISP)]
for tag in TAGS:
    wins = json.load(open(os.path.join(ROW, tag + "-windows.json")))["windows"]
    tips = [w for w in wins if w.get("tooltip") and not w.get("deleted")]
    if not tips:
        print(tag, "no tooltip")
        ok = False
        continue
    tx, ty = dev(tips[-1]["fg"][0]) + px, dev(tips[-1]["fg"][1]) + py
    im = np.asarray(Image.open(os.path.join(ROW, tag + ".png")).convert("RGB")).astype(float)
    for e in (0, 1):
        eye = im[:, e * W:(e + 1) * W]
        own, other = views[e], views[1 - e]
        y0, y1 = ph // 2 + 4, ph - dev(8)

        def fit(c, sx, sy):
            x0, x1 = pw * c // 4 + 4, pw * (c + 1) // 4 - 4
            p = eye[ty + sy + y0:ty + sy + y1, tx + sx + x0:tx + sx + x1]
            if p.shape[0] != y1 - y0 or p.shape[1] != x1 - x0:
                return None
            mid = lambda a: (a - a.mean((0, 1))).ravel()
            a = np.stack([mid(own[y0:y1, x0:x1]), mid(other[y0:y1, x0:x1])], 1)
            b = mid(p)
            k, *_ = np.linalg.lstsq(a, b, rcond=None)
            return k[0], k[1], 1 - ((b - a @ k) ** 2).sum() / max((b ** 2).sum(), 1e-9)

        best = max(((fit(3, sx, sy) or (0, 0, -1))[2], sx, sy) for sx in range(-14, 15) for sy in range(-2, 3))
        for c, al in ((3, "none"),) if OPAQUE else ((1, "1/4"), (2, "1/2"), (3, "3/4")):
            r = fit(c, best[1], best[2])
            part = abs(r[1]) / max(r[0], 1e-6)
            bad = not (0 <= part <= BOUND)
            gone = r[0] < FLOOR or r[2] < FIT
            ok = ok and not bad and not gone
            print("%s %s eye, alpha %s: own view %.3f, the other eye's %.3f, other/own %.3f%s (fit R2 %.2f, moved %d,%d)" % (
                tag, "right" if e else "left", al, r[0], r[1], part,
                " THE WINDOW'S PICTURE IS NOT THERE" if gone else " THE OTHER EYE'S PICTURE" if bad else "", r[2], best[1], best[2]))
        seen += 1
print("VERDICT", "PASS" if ok and seen else "FAIL", "%d eyes, bound %.2f, own view at least %.2f, fit at least %.2f" % (seen, BOUND, FLOOR, FIT))
sys.exit(0 if ok and seen else 1)
