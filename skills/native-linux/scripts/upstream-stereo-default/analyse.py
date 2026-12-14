#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""analyse.py ROW_DIR [OUTPUT_WIDTH]: read a row's captures against the film's known eyes and print one JSON line.

The film (make-film.sh): two 960x540 eyes side by side, left eye red (220,30,30) with a white 100x100 square at x
470..569, right eye blue (30,30,220) with the square at x 350..449, both at y 220..319. So in its own pixels the square
stands 120 px further right in the left eye than in the right eye (left minus right = +120).
A capture twice the output's width is a pair (left eye first); one at the output's width is one picture.
For each picture: the film's area (rows and columns that hold many saturated pixels), its colour, and the white square's
centre. A red area with the square at the left eye's place is the left eye; blue with the square at the right eye's
place is the right eye; an area that is neither, with the square's colours split over the channels, is an anaglyph.
"""
import glob, json, os, sys
import numpy as np
from PIL import Image


def region(px):
    f = px.astype(np.int16)
    sat = (f.max(axis=2) - f.min(axis=2)) > 80
    rows = np.where(sat.sum(axis=1) > 60)[0]
    cols = np.where(sat.sum(axis=0) > 60)[0]
    if len(rows) == 0 or len(cols) == 0:
        return None
    y0, y1, x0, x1 = rows.min(), rows.max() + 1, cols.min(), cols.max() + 1
    a = f[y0:y1, x0:x1]
    s = sat[y0:y1, x0:x1]
    med = [int(v) for v in np.median(a[s], axis=0)] if s.any() else None
    white = (a.min(axis=2) > 200)
    out = {"box": [int(x0), int(y0), int(x1 - x0), int(y1 - y0)], "colour": med,
           "saturated": int(s.sum()), "white": int(white.sum())}
    if white.sum() > 20:
        ys, xs = np.nonzero(white)
        out["squareCentre"] = [round(float(xs.mean()) + x0, 2), round(float(ys.mean()) + y0, 2)]
        out["squareRel"] = round((float(xs.mean())) / max(1, x1 - x0), 4)
    # where each channel is high: a red-cyan picture splits the square over R and G/B
    hiG = (a[..., 1] > 150) & (a[..., 0] < 200)
    hiR = (a[..., 0] > 200) & (a[..., 1] < 120)
    if hiG.sum() > 20:
        out["greenHighCentreX"] = round(float(np.nonzero(hiG)[1].mean()) + x0, 2)
    out["redHighPx"] = int(hiR.sum())
    # in a red-cyan picture of this film the left eye's square is bright red-magenta (R high, G low) and the right
    # eye's square is cyan-white (G high): their centres stand apart by the square's own shift
    sqR = (a[..., 0] > 240) & (a[..., 1] < 100)
    if sqR.sum() > 20:
        out["redSquareCentreX"] = round(float(np.nonzero(sqR)[1].mean()) + x0, 2)
    out["greenHighPx"] = int(hiG.sum())
    return out


def kind(r):
    if r is None:
        return "no film"
    c = r["colour"]
    if c is None:
        return "no film"
    R, G, B = c
    if R > 150 and G < 90 and B < 90:
        return "red (left eye)"
    if B > 150 and R < 90 and G < 90:
        return "blue (right eye)"
    return "mixed %s" % c


def main():
    row = sys.argv[1]
    width = int(sys.argv[2]) if len(sys.argv) > 2 else 1920
    caps = []
    for png in sorted(glob.glob(os.path.join(row, "capture-*.png"))):
        px = np.asarray(Image.open(png).convert("RGB"))
        h, w = px.shape[:2]
        info = {}
        j = png[:-4] + ".json"
        try:
            info = json.loads(open(j).read().strip().splitlines()[-1])
        except Exception:
            pass
        c = {"file": os.path.basename(png), "size": [w, h], "info": info}
        if w == 2 * width:
            L, R = region(px[:, :width]), region(px[:, width:])
            c["pair"] = True
            c["left"], c["right"] = L, R
            c["leftKind"], c["rightKind"] = kind(L), kind(R)
            same = np.abs(px[:, :width].astype(np.int16) - px[:, width:].astype(np.int16)).max(axis=2) > 8
            c["pixelsDifferingEyes"] = int(same.sum())
            if L and "redSquareCentreX" in L and "greenHighCentreX" in L:
                c["anaglyphSquareShift"] = round(L["redSquareCentreX"] - L["greenHighCentreX"], 2)
                c["predictedShift"] = round(120 * L["box"][2] / 960.0, 2)
            if L and R and "squareCentre" in L and "squareCentre" in R:
                shift = L["squareCentre"][0] - R["squareCentre"][0]
                scale = L["box"][2] / 960.0
                c["shiftLeftMinusRight"] = round(shift, 2)
                c["predictedShift"] = round(120 * scale, 2)
                c["verticalShift"] = round(L["squareCentre"][1] - R["squareCentre"][1], 2)
                diff = np.abs(px[:, :width].astype(np.int16) - px[:, width:].astype(np.int16)).max(axis=2) > 8
                c["pixelsDiffering"] = int(diff.sum())
                x0, y0, bw, bh = L["box"]
                inside = np.zeros_like(diff)
                inside[max(0, y0 - 2):y0 + bh + 2, max(0, x0 - 2):x0 + bw + 2] = True  # the scaled film's own edge
                c["pixelsDifferingOutsideFilm"] = int((diff & ~inside).sum())
        else:
            P = region(px)
            c["pair"] = False
            c["picture"] = P
            c["pictureKind"] = kind(P)
            if P and "redSquareCentreX" in P and "greenHighCentreX" in P:
                c["anaglyphSquareShift"] = round(P["redSquareCentreX"] - P["greenHighCentreX"], 2)
                c["predictedShift"] = round(120 * P["box"][2] / 960.0, 2)
        caps.append(c)
    print(json.dumps({"row": os.path.basename(row.rstrip("/")), "captures": caps}))


if __name__ == "__main__":
    main()
