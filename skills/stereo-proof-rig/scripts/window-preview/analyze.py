#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""analyze.py ROWDIR [W]: judge every window preview captured in a row 1309 rig session.

For each hover capture (hover-sS-eE.png with its KWin window list), the tooltip's frame comes from KWin; inside it, the
previews are the textured boxes (the test windows are 8x8-block textures; the tooltip's own background is smooth). Each
box is read in each eye of a stereo capture (left half, right half) or once in a 2D capture:
  aspect     width/height of the box (a window of 640x400 is 1.6; its pair squeezed into one picture is 3.2)
  halves     normalised correlation of the box's left half with its right half (a 2D window's squeezed pair is two
             equal copies: near 1; one whole window: near 0)
  bars       where the marker bars are, as a fraction of the box width (green: the 2D program; red: the left eye of a 3D
             window; blue: its right eye)
Per preview, between the eyes: the box's place (the tooltip's own depth), then the shift of the content inside the box
that makes the right eye's best match of the left eye's (block matching on the same rows, 0.25 px steps), with the
residual error; the 2D window's eyes must be alike (shift 0), a 3D window's must differ by its disparity scaled to the box.
The verdict per preview: "pair" (the squeezed pair, the fault), "one-eye" (one whole window), or "unclear".
Continuation 2: CAPTURES (environment, a glob in ROWDIR; default hover-s*-e*.png) picks other captures, each with its
NAME-windows.json (scenarios.sh's cap); the screen is the hover-sS number, else 0. SCALE is Virtual-0's scale: KWin
gives the tooltip's frame in logical pixels, the capture is in device pixels.
"""
import glob, json, os, re, sys
import numpy as np
from PIL import Image

row = sys.argv[1]
W = int(sys.argv[2]) if len(sys.argv) > 2 else 1920
DISP = 24  # wpclient's disparity, pixels of the window
results = []


def boxes_in(region):
    """the previews of a tooltip region: the samples that differ from the tooltip's own background (its median colour)
    by more than 60 in a channel, the band of rows where they fill most of the width, and in it the runs of columns"""
    r = region.astype(int)
    bg = np.median(r.reshape(-1, 3), axis=0)
    content = np.abs(r - bg).max(axis=2) > 60
    rowfrac = content.mean(axis=1)
    band = np.where(rowfrac > 0.35)[0]
    if len(band) < 15:
        return []
    y0, y1 = band.min(), band.max() + 1
    colfrac = content[y0:y1].mean(axis=0)
    cols = colfrac > 0.5
    segs, start = [], None
    for x, on in enumerate(list(cols) + [False]):
        if on and start is None:
            start = x
        elif not on and start is not None:
            if segs and start - segs[-1][1] <= 2:
                segs[-1] = (segs[-1][0], x)
            else:
                segs.append((start, x))
            start = None
    out = []
    for x0, x1 in segs:
        if x1 - x0 < 30:
            continue
        rows = np.where(content[:, x0:x1].mean(axis=1) > 0.5)[0]
        rows = rows[(rows >= y0 - 4) & (rows < y1 + 4)]
        if len(rows) < 15:
            continue
        out.append((x0, int(rows.min()), x1, int(rows.max()) + 1))
    return out


def ncc(a, b):
    a = a.astype(float).ravel(); b = b.astype(float).ravel()
    a -= a.mean(); b -= b.mean()
    d = np.sqrt((a * a).sum() * (b * b).sum())
    return float((a * b).sum() / d) if d else 0.0


def bars(box):
    """the marker bars in the top fifth of a box: runs of columns at least a tenth of the box wide where two or more
    rows have the bar's colour (the texture's blocks of such a colour are single and scattered)"""
    b = box.astype(int)
    top = b[: max(4, b.shape[0] // 5)]
    found = {}
    for name, test in (("green", (top[..., 1] > 150) & (top[..., 0] < 70) & (top[..., 2] < 70)),
                       ("red", (top[..., 0] > 170) & (top[..., 1] < 70) & (top[..., 2] < 70)),
                       ("blue", (top[..., 2] > 170) & (top[..., 0] < 70) & (top[..., 1] < 70))):
        cols = test.sum(axis=0) >= 2
        runs, start = [], None
        for x, on in enumerate(list(cols) + [False]):
            if on and start is None:
                start = x
            elif not on and start is not None:
                runs.append((start, x)); start = None
        runs = [r for r in runs if r[1] - r[0] >= max(4, b.shape[1] // 10)]
        if runs:
            found[name] = [[round(r[0] / b.shape[1], 3), round(r[1] / b.shape[1], 3)] for r in runs]
    return found


def shift_between(left, right, max_shift=40):
    """the horizontal shift s (right eye = left eye moved by s) that best matches, on the same rows, 0.25 px steps"""
    L = left.astype(float).mean(axis=2); R = right.astype(float).mean(axis=2)
    h = min(L.shape[0], R.shape[0]); w = min(L.shape[1], R.shape[1])
    L = L[2:h - 2, :w]; R = R[2:h - 2, :w]
    xs = np.arange(w, dtype=float)
    best = None
    m = max_shift + 2
    for s in np.arange(-max_shift, max_shift + 0.001, 0.25):
        # R(x) compared with L(x - s), inside the part both cover
        src = xs[m:w - m] - s
        i0 = np.floor(src).astype(int); f = src - i0
        Ls = L[:, i0] * (1 - f) + L[:, i0 + 1] * f
        err = float(np.abs(Ls - R[:, m:w - m]).mean())
        if best is None or err < best[1]:
            best = (float(s), err)
    zero = float(np.abs(L[:, m:w - m] - R[:, m:w - m]).mean())
    return {"shift": best[0], "error": round(best[1], 2), "error_at_0": round(zero, 2)}


def window_widths(wins, aspect):
    """the widths of the test windows a preview of this aspect can be of, from KWin's own window list at the capture: the
    disparity is a number of the window's own pixels, so the shift predicted in the preview follows from the real width
    (a fixed 640 printed half the true figure for a window of 320). More than one width is printed as more than one."""
    tests = [w["fg"] for w in wins if w.get("caption", "").startswith("wp1309-") and w["fg"][3]]
    fit = [g for g in tests if abs(g[2] / g[3] - aspect) < 0.12]
    return sorted({g[2] for g in fit or tests})


SCALE = float(os.environ.get("SCALE", "1"))
for png in sorted(glob.glob(os.path.join(row, os.environ.get("CAPTURES", "hover-s*-e*.png")))):
    tag = os.path.basename(png)[:-4]
    m = re.match(r"hover-s(\d+)", tag)
    scr = int(m.group(1)) if m else 1 if tag.endswith(("-from2d", "-other")) else 0
    if not os.path.exists(os.path.join(row, tag + "-windows.json")):
        continue
    wins = json.load(open(os.path.join(row, tag + "-windows.json")))["windows"]
    tips = [w for w in wins if w.get("tooltip") and not w.get("deleted")]
    img = np.asarray(Image.open(png).convert("RGB"))
    stereo = img.shape[1] == 2 * W
    eyes = [img[:, :W], img[:, W:]] if stereo else [img]
    entry = {"capture": tag, "stereo": stereo, "tooltips": len(tips)}
    if not tips:
        entry["verdict"] = "no tooltip"
        results.append(entry)
        continue
    t = tips[-1]
    x, y, w, h = t["fg"]
    if scr == 0 and SCALE != 1:
        x, y, w, h = round(x * SCALE), round(y * SCALE), round(w * SCALE), round(h * SCALE)
    x -= scr * round(W / SCALE)
    pad = 24
    per_eye = []
    for e, eye in enumerate(eyes):
        x0, y0 = max(0, x - pad), max(0, y)
        reg = eye[y0:y + h, x0:x + w + pad]
        bx = boxes_in(reg)
        per_eye.append([(b[0] + x0, b[1] + y0, b[2] + x0, b[3] + y0) for b in bx])
    entry["tooltip"] = [x, y, w, h]
    previews = []
    for i, b0 in enumerate(per_eye[0]):
        p = {"index": i, "eyes": []}
        for e, eye in enumerate(eyes):
            if i >= len(per_eye[e]):
                p["eyes"].append(None)
                continue
            bx = per_eye[e][i]
            box = eye[bx[1]:bx[3], bx[0]:bx[2]]
            bw, bh = box.shape[1], box.shape[0]
            half = bw // 2
            p["eyes"].append({"box": [int(v) for v in bx], "aspect": round(bw / bh, 3),
                              "halves": round(ncc(box[:, :half], box[:, half:2 * half]), 3), "bars": bars(box)})
        a = [q["aspect"] for q in p["eyes"] if q]
        hv = [q["halves"] for q in p["eyes"] if q]
        if a and all(v > 2.4 for v in a):
            p["verdict"] = "pair"
        elif a and all(1.3 < v < 2.0 for v in a):
            p["verdict"] = "one-eye"
        else:
            p["verdict"] = "unclear"
        if stereo and all(p["eyes"]):
            bl, br = p["eyes"][0]["box"], p["eyes"][1]["box"]
            hh = min(bl[3] - bl[1], br[3] - br[1]); ww = min(bl[2] - bl[0], br[2] - br[0])
            L = eyes[0][bl[1]:bl[1] + hh, bl[0]:bl[0] + ww]; R = eyes[1][br[1]:br[1] + hh, br[0]:br[0] + ww]
            p["box_shift"] = [br[0] - bl[0], br[1] - bl[1]]
            p["content"] = shift_between(L, R)
            p["expected_3d_shift"] = [round(-DISP * ww / float(v), 2) for v in window_widths(wins, ww / hh)]
        previews.append(p)
    entry["previews"] = previews
    results.append(entry)
json.dump(results, open(os.path.join(row, "analysis.json"), "w"), indent=1)
for r in results:
    line = [r["capture"], "stereo" if r["stereo"] else "2D"]
    for p in r.get("previews", []):
        s = "%d:%s" % (p["index"], p["verdict"])
        s += " aspect=" + "/".join(str(q["aspect"]) if q else "-" for q in p["eyes"])
        s += " halves=" + "/".join(str(q["halves"]) if q else "-" for q in p["eyes"])
        s += " bars=" + "/".join(";".join("%s@%s" % (k, ",".join("%.2f-%.2f" % (a, b) for a, b in v)) for k, v in sorted(q["bars"].items())) if q else "-" for q in p["eyes"])
        if "content" in p:
            s += " box_shift=%s content_shift=%.2f err=%.2f err0=%.2f expect3d=%s" % (p["box_shift"], p["content"]["shift"], p["content"]["error"], p["content"]["error_at_0"], "|".join("%.2f" % v for v in p["expected_3d_shift"]) or "?")
        line.append(s)
    if "verdict" in r:
        line.append(r["verdict"])
    print(" | ".join(line))
