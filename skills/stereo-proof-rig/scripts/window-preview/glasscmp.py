#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""glasscmp.py ROW3D ROW2D: settled 3 of continuation 3. Each eye of a preview on a 3D output against the stock one-eye
picture of the same window on a 2D output, the tooltip aligned by its own depth (the whole shift that matches best in
-6..6 px). For each task entry: the greatest and the mean level difference inside every preview's rectangle (one pixel
from its edge left out: the two are resampled by different programs there), for a test window with see-through columns
the mean colour of each column (alpha 0, 1/4, 1/2, 3/4) in both pictures, and for the other entries (GLASS names the
test windows' captures; the rest are decorated windows) the outermost pixel of each corner, where a rounded corner is
see-through. VERDICT PASS when no column's mean colour differs by more than LIMIT levels (4) and no corner's pixel by more
than CORNER levels (12: the compositor's filter and the toolkit's are two)."""
import glob, json, os, sys
import numpy as np
from PIL import Image

A, B = sys.argv[1:3]
LIMIT, CORNER = 4, 12
W = 1920
ok, seen = True, 0
rgb = lambda a: [int(round(v)) for v in a.reshape(-1, 3).mean(axis=0)]


def tip(row, tag):
    wins = json.load(open(os.path.join(row, tag + "-windows.json")))["windows"]
    t = [w for w in wins if w.get("tooltip") and not w.get("deleted")]
    return t[-1]["fg"] if t else None


def layers(row):
    """the places of the layers of a 3D row from the log, one for each hover in turn: rectangles of the tooltip's surface"""
    import re
    out = []
    for m in re.finditer(r"the layer at QRect\((\d+),(\d+) (\d+)x(\d+)\)", open(os.path.join(row, "plasmashell.log")).read()):
        r = tuple(int(v) for v in m.groups())
        out.append(r)
    return out


places = layers(A)
for png in sorted(glob.glob(os.path.join(A, "hover-s0-e*.png"))):
    tag = os.path.basename(png)[:-4]
    ta, tb = tip(A, tag), tip(B, tag)
    if not ta or not tb or ta[2:] != tb[2:]:
        print(tag, "tooltips", ta, tb, "not the same: not compared")
        ok = False
        continue
    x, y, w, h = [int(round(v)) for v in ta]
    u, v0 = int(round(tb[0])), int(round(tb[1]))  # the 2D output's tooltip may stand elsewhere: each is cut at its own place
    a = np.asarray(Image.open(png).convert("RGB")).astype(int)
    b = np.asarray(Image.open(os.path.join(B, tag + ".png")).convert("RGB")).astype(int)[:, :W]
    i = int(tag.rsplit("e", 1)[1])
    glass = tag in os.environ.get("GLASS", "").split()
    for e in (0, 1):
        eye = a[:, e * W:(e + 1) * W]
        ref = b[v0:v0 + h, u:u + w]
        best = min(range(-6, 7), key=lambda s: np.abs(eye[y:y + h, x + s:x + s + w] - ref).mean() if x + s >= 0 else 1e9)
        pic = eye[y:y + h, x + best:x + best + w]
        for rx, ry, rw, rh in places[i:i + 1]:
            p, q = pic[ry + 1:ry + rh - 1, rx + 1:rx + rw - 1], ref[ry + 1:ry + rh - 1, rx + 1:rx + rw - 1]
            d = np.abs(p - q)
            line = "%s eye %d (tooltip moved %d) preview at %s: greatest %d mean %.2f" % (tag, e, best, (rx, ry, rw, rh), d.max(), d.mean())
            for name, ys, xs in (("top-left", 0, 0), ("top-right", 0, 1), ("bottom-left", 1, 0), ("bottom-right", 1, 1)):
                if glass:
                    break
                yy, xx = ry if not ys else ry + rh - 1, rx if not xs else rx + rw - 1
                pc, qc = rgb(pic[yy, xx]), rgb(ref[yy, xx])
                worst = max(abs(m - n) for m, n in zip(pc, qc))
                line += "; %s %s/%s" % (name, pc, qc)
                if worst > CORNER:
                    ok = False
                    line += " DIFFERS"
            print(line)
            if glass:
                for c, al in enumerate(("0", "1/4", "1/2", "3/4")):
                    x0, x1 = rx + rw * c // 4 + 4, rx + rw * (c + 1) // 4 - 4
                    y0, y1 = ry + rh // 2 + 4, ry + rh - 12
                    pc, qc = rgb(pic[y0:y1, x0:x1]), rgb(ref[y0:y1, x0:x1])
                    worst = max(abs(m - n) for m, n in zip(pc, qc))
                    print("   column of alpha %-3s: this eye %s, stock %s, greatest mean difference %d%s" % (al, pc, qc, worst, " DIFFERS" if worst > LIMIT else ""))
                    ok = ok and worst <= LIMIT
            seen += 1
print("VERDICT", "PASS" if ok and seen else "FAIL", "%d previews compared" % seen)
