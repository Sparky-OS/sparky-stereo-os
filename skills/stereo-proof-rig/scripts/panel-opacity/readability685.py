#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# readability685.py CASE COLORS WALLPAPERS_DIR [EXTRA_PICTURE ...]: every panel text colour of a look over every
# wallpaper, from one login's measured blend (queue row 685).
# A panel drawn over a wallpaper W gives, per pixel of its body, B = B_black + (1 - alpha) * W, where B_black is the
# capture over a black wallpaper and alpha = 1 - (white - black)/255 (both from CASE/free-black.png and free-white.png,
# the panel's place from CASE/win-start.json). Each wallpaper is drawn as Plasma's Image and Stereo Image draw it on a
# 1920x1080 2D output (Scaled and Cropped; a package's 1920x1080.png, else its largest picture). The text colours are
# the Plasma style's [Colors:Window] Foreground* and [Colors:Button] ForegroundNormal; each is given its worst contrast
# (1st percentile over the body) per wallpaper. With pic-NAME.png captures in CASE, the model is checked against them
# (the median and 99th percentile of |predicted - captured| over the body). Prints JSON.
import configparser
import glob
import json
import os
import sys

import numpy as np
from PIL import Image

case, colors, walldir = sys.argv[1], sys.argv[2], sys.argv[3]
extra = sys.argv[4:]


def lum(rgb):
    c = np.asarray(rgb, float) / 255
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return 0.2126 * c[..., 0] + 0.7152 * c[..., 1] + 0.0722 * c[..., 2]


def ratio(a, b):
    return (np.maximum(a, b) + 0.05) / (np.minimum(a, b) + 0.05)


def cover(path, w=1920, h=1080):
    im = Image.open(path).convert("RGB")
    s = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * s), round(im.height * s)), Image.BILINEAR)
    x0, y0 = (im.width - w) // 2, (im.height - h) // 2
    return np.asarray(im.crop((x0, y0, x0 + w, y0 + h))).astype(float)


cp = configparser.ConfigParser(interpolation=None)
cp.optionxform = str
cp.read(colors)
texts = [(f"Window:{k}", [int(x) for x in v.split(",")[:3]]) for k, v in cp["Colors:Window"].items() if k.startswith("Foreground")]
texts.append(("Button:ForegroundNormal", [int(x) for x in cp["Colors:Button"]["ForegroundNormal"].split(",")[:3]]))

walls = {"black": np.zeros((1080, 1920, 3)), "white": np.full((1080, 1920, 3), 255.0)}
for d in sorted(glob.glob(os.path.join(walldir, "*"))):
    imgs = os.path.join(d, "contents/images")
    if not os.path.isdir(imgs):
        continue
    f = os.path.join(imgs, "1920x1080.png")
    if not os.path.exists(f):
        f = max(glob.glob(os.path.join(imgs, "*.png")) + glob.glob(os.path.join(imgs, "*.jpg")), key=os.path.getsize)
    walls[os.path.basename(d)] = cover(f)
for p in extra:
    walls[os.path.splitext(os.path.basename(p))[0]] = cover(p)

def blends(mode, winfile):
    """Each panel's place, its capture over black and its alpha per pixel, and its body, for one moment of the login."""
    black = np.asarray(Image.open(os.path.join(case, f"{mode}-black.png")).convert("RGB")).astype(float)
    white = np.asarray(Image.open(os.path.join(case, f"{mode}-white.png")).convert("RGB")).astype(float)
    res = []
    for d in [w for w in json.load(open(os.path.join(case, winfile))) if w.get("dock")]:
        x, y, w, h = (int(round(d[k])) for k in ("x", "y", "w", "h"))
        b, wt = black[y:y + h, x:x + w], white[y:y + h, x:x + w]  # on a 3D output: the left eye
        alpha = 1 - (wt - b).mean(axis=2) / 255
        bg = (alpha > 0.03) & (alpha < 0.97)
        body = bg & (np.abs(alpha - np.median(alpha[bg])) * 255 <= 16) if bg.any() else bg
        if body.any():
            body &= (np.abs(b - np.median(b[body], axis=0)).max(axis=2) <= 12)  # the glass itself, not an icon's or a glyph's edge
        res.append((x, y, w, h, b, alpha, body))
    return res


out = {"case": os.path.basename(case.rstrip("/")), "colors": colors, "panels": []}
for x, y, w, h, b, alpha, body in blends("free", "win-start.json"):
    if not body.any():  # no glass at the panel's own level (a panel drawn opaque, or a capture that missed it)
        out["panels"].append({"frame": [x, y, w, h], "glass": "none found"})
        continue
    a = alpha[body][:, None]
    panel = {"frame": [x, y, w, h], "alpha8": round(float(np.median(alpha[body])) * 255, 1), "body_px": int(body.sum()),
             "surface_over_black": [round(float(v), 1) for v in np.median(b[body], axis=0)], "walls": {}}
    for name, img in walls.items():
        pred = b[body] + (1 - a) * img[y:y + h, x:x + w][body]
        lb = lum(pred)
        panel["walls"][name] = {k: round(float(np.percentile(ratio(lb, float(lum(rgb))), 1)), 2) for k, rgb in texts}
    out["panels"].append(panel)
# the model against the captures over pictures (taken with the window maximized: the max-* blend and frames)
out["model_check"] = {}
pics = sorted(glob.glob(os.path.join(case, "pic-*.png")))
if pics:
    for i, (x, y, w, h, b, alpha, body) in enumerate(blends("max", "win-max.json")):
        if not body.any():
            continue
        a = alpha[body][:, None]
        for f in pics:
            name = os.path.basename(f)[4:-4]
            src = {"default": "SparkyOSOxygen", "kubabbar": "kubabbar-glass", "flatwide": "flat-wide-3440x1440"}.get(name, name)
            if src not in walls:
                continue
            cap = np.asarray(Image.open(f).convert("RGB")).astype(float)[y:y + h, x:x + w]
            pred = b[body] + (1 - a) * walls[src][y:y + h, x:x + w][body]
            diff = np.abs(pred - cap[body]).max(axis=1)
            out["model_check"][f"panel{i}-{name}"] = {"median": round(float(np.median(diff)), 1), "p99": round(float(np.percentile(diff, 99)), 1)}
out["texts"] = dict(texts)
print(json.dumps(out))
