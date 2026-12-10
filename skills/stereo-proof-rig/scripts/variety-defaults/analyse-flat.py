#!/usr/bin/env python3
"""analyse-flat.py ROWS PICS: continuation 5's rows (rows-flat.sh) read again on the host. For each row: the desktop's
type and settings (settings*.txt), Variety's word where it applies (flat-save.txt), and each capture measured per eye
against what it could show of the row's picture: "whole" (the picture as one), "left half" and "right half" (its halves,
the views if it were a side-by-side pair), each filled to the eye as Plasma fills a wallpaper by default (scaled to
cover, centred, cropped), compared at 480x270 by the mean absolute difference (0..255); the closest is what a person
sees. The panel strip at the bottom is left out (the lowest 8 %)."""
import glob, os, sys
import numpy as np
from PIL import Image

rows, pics = sys.argv[1], sys.argv[2]
SW, SH = 1920, 1080


def fill(im, w, h):
    s = max(w / im.width, h / im.height)
    r = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.BILINEAR)
    x, y = (r.width - w) // 2, (r.height - h) // 2
    return r.crop((x, y, x + w, y + h))


def arr(im):
    a = np.asarray(im.resize((480, 270), Image.BILINEAR).convert("RGB"), dtype=np.float32)
    return a[: int(270 * 0.92)]


def measure(capture, picture):
    cap = Image.open(capture).convert("RGB")
    pic = Image.open(picture).convert("RGB")
    w2 = pic.width // 2
    preds = {"whole": arr(fill(pic, SW, SH)), "left half": arr(fill(pic.crop((0, 0, w2, pic.height)), SW, SH)),
             "right half": arr(fill(pic.crop((w2, 0, pic.width, pic.height)), SW, SH))}
    eyes = [("left eye", cap.crop((0, 0, SW, cap.height))), ("right eye", cap.crop((SW, 0, 2 * SW, cap.height)))] \
        if cap.width >= 2 * SW else [("one picture", cap)]
    out = []
    for name, eye in eyes:
        e = arr(eye)
        scores = {k: float(np.abs(e - v).mean()) for k, v in preds.items()}
        best = min(scores, key=scores.get)
        out.append("%s: %s (%s)" % (name, best, ", ".join("%s %.1f" % (k, v) for k, v in scores.items())))
    return out


def read(p):
    try:
        return open(p).read().strip()
    except OSError:
        return ""


for case in sorted(glob.glob(os.path.join(rows, "*/"))):
    name = os.path.basename(case.rstrip("/"))
    if name == "prep-image":
        continue
    marks = read(os.path.join(case, "marks.txt"))
    pic = "unmarked-pair-3840x1080.jpg" if "-pair-" in name else "flat-ultrawide-3440x1440.jpg"
    print("==", name)
    print("  settings:", read(os.path.join(case, "settings.txt")).replace("\n", " | ")[:260])
    fs = read(os.path.join(case, "flat-save.txt"))
    if fs:
        print("  variety:", fs.split("\t", 1)[-1])
    for cap in ("capture.png", "capture-enable3d.png"):
        p = os.path.join(case, cap)
        if os.path.exists(p):
            if cap != "capture.png":
                print("  after Enable 3D:", read(os.path.join(case, "settings-enable3d.txt")).replace("\n", " | ")[:200])
            for line in measure(p, os.path.join(pics, pic)):
                print("  ", cap, line)
