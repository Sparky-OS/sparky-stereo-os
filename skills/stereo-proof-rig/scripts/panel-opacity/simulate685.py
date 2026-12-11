#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# simulate685.py CASE COLORS OUT: SIMULATED pictures of the choices that remain for a panel's text over any wallpaper
# (queue row 685, continuation 1), made from one 2D login's real captures with a window maximized: max-black.png and
# max-white.png give each pixel of each panel its alpha and its glass (alpha * glass = the capture over black), and each
# pic-NAME.png then gives the picture behind the panel, W = (capture - capture over black) / (1 - alpha). Each choice
# judges the style's [Colors:Window] ForegroundNormal, the panel's texts, and redraws the panel's glass pixels (text and icons, alpha 0.9 or more, are kept as captured):
#   now        the capture itself
#   backdrop   what shows through the panel is transformed as KWin's removed contrast pass did, b = s * W + m, with the
#              gentlest s and m that give every text colour of the style 4.5:1 over any picture (s as large as allowed)
#   level      the panel less transparent: alpha raised to the lowest level that gives 4.5:1 over any picture
# Writes OUT/NAME-CHOICE.png (the bottom 240 and, for a top bar, the top 120 rows) with a caption band saying
# SIMULATED, and prints JSON with each panel's s, m and level and the worst text contrast each choice gives.
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

case, colors, out = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(out, exist_ok=True)


def lum(rgb):
    c = np.asarray(rgb, float) / 255
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return 0.2126 * c[..., 0] + 0.7152 * c[..., 1] + 0.0722 * c[..., 2]


def value_for(l):  # the sRGB value (0..255) of a grey of relative luminance l
    v = 12.92 * l if l <= 0.0031308 else 1.055 * l ** (1 / 2.4) - 0.055
    return 255 * v


texts = []
group = None
for raw in open(colors):
    raw = raw.strip()
    if raw.startswith("["):
        group = raw
    elif group == "[Colors:Window]" and raw.startswith("ForegroundNormal="):  # the panel's texts, as in the row's tables
        texts.append([int(x) for x in raw.split("=", 1)[1].split(",")[:3]])
lt = [float(lum(t)) for t in texts]

b0 = np.asarray(Image.open(os.path.join(case, "max-black.png")).convert("RGB")).astype(float)
b1 = np.asarray(Image.open(os.path.join(case, "max-white.png")).convert("RGB")).astype(float)
docks = [w for w in json.load(open(os.path.join(case, "win-max.json"))) if w.get("dock")]
report = {"case": os.path.basename(case.rstrip("/")), "panels": []}
plans = []
for d in docks:
    x, y, w, h = (int(round(d[k])) for k in ("x", "y", "w", "h"))
    a = 1 - (b1[y:y + h, x:x + w] - b0[y:y + h, x:x + w]).mean(axis=2) / 255
    band = (a > 0.03) & (a < 0.97)
    body = band & (np.abs(a - np.median(a[band])) * 255 <= 16)
    # the glass itself: its own level and its own colour over black (an icon's or a glyph's edge is neither)
    body &= np.abs(b0[y:y + h, x:x + w] - np.median(b0[y:y + h, x:x + w][body], axis=0)).max(axis=2) <= 12
    glass = body
    alpha = float(np.median(a[body]))
    sa = np.median(b0[y:y + h, x:x + w][body], axis=0)          # alpha * glass colour
    glass_rgb = sa / alpha
    dark_glass = float(lum(glass_rgb)) < 0.18
    # the background's luminance must stay on the far side of every text colour by 4.5:1
    # per pixel of the glass (its level and colour run across a gradient); as the contrast is judged on the worst 1 %,
    # the plan takes the 1st (or 99th) percentile of what each pixel needs
    sa_px = b0[y:y + h, x:x + w][body].mean(axis=1)
    a_px = a[body]
    g_px = sa_px / a_px
    if dark_glass:   # light texts: the brightest background allowed
        lb = min((l + 0.05) / 4.5 - 0.05 for l in lt)
        vmax = value_for(max(lb, 0.0))
        s = float(np.clip(np.percentile((vmax - sa_px) / ((1 - a_px) * 255), 1), 0.0, 1.0))
        m = 0.0
        level = float(np.percentile((255 - vmax) / np.maximum(255 - g_px, 1e-3), 99))   # alpha at which white shows as vmax
    else:            # dark texts: the darkest background allowed
        lb = max(4.5 * (l + 0.05) - 0.05 for l in lt)
        vmin = value_for(min(lb, 1.0))
        m = float(np.clip(np.percentile((vmin - sa_px) / ((1 - a_px) * 255), 99), 0.0, 1.0))
        s = 1 - m
        level = float(np.percentile(vmin / np.maximum(g_px, 1e-3), 99))                # alpha at which black shows as vmin
    level = min(1.0, max(alpha, level))
    plans.append((x, y, w, h, a, glass, sa, glass_rgb, alpha, s, m, level))
    report["panels"].append({"frame": [x, y, w, h], "alpha8": round(alpha * 255, 1), "glass": [round(v, 1) for v in glass_rgb],
                             "backdrop_scale_s": round(s, 3), "backdrop_offset_m": round(m, 3),
                             # KWin's removed contrast pass: b = contrast * intensity * W + (1 - contrast) / 2, so its offset is at
                             # most 0.5; a larger one cannot be had from it
                             "kwin_contrast_equivalent": ({"contrast": round(1 - 2 * m, 3), "intensity": round(s / (1 - 2 * m), 3)}
                                                          if m < 0.5 else "not expressible: offset above 0.5"),
                             "level8": round(level * 255, 1)})


def caption(img, text):
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 900, 22), fill=(255, 255, 255))
    d.text((6, 5), text, fill=(0, 0, 0))


shots = [(f[4:-4], f) for f in sorted(os.listdir(case)) if f.startswith("pic-") and f.endswith(".png")]
shots += [("white", "max-white.png"), ("black", "max-black.png")]  # where the failures are: a white and a black wallpaper
for name, f in shots:
    cap = np.asarray(Image.open(os.path.join(case, f)).convert("RGB")).astype(float)
    sims = {"now": cap.copy(), "backdrop": cap.copy(), "level": cap.copy()}
    worst = {}
    for i, (x, y, w, h, a, glass, sa, glass_rgb, alpha, s, m, level) in enumerate(plans):
        reg = cap[y:y + h, x:x + w]
        aa = a[..., None]
        wall = np.clip((reg - b0[y:y + h, x:x + w]) / np.maximum(1 - aa, 1e-3), 0, 255)
        g = glass[..., None]
        bd = b0[y:y + h, x:x + w] + (1 - aa) * np.clip(s * wall + m * 255, 0, 255)
        gpx = b0[y:y + h, x:x + w] / np.maximum(aa, 1e-3)
        lv = level * gpx + (1 - level) * wall
        sims["backdrop"][y:y + h, x:x + w] = np.where(g, bd, reg)
        sims["level"][y:y + h, x:x + w] = np.where(g, lv, reg)
        for k, img in sims.items():
            bg = lum(img[y:y + h, x:x + w][glass])
            worst.setdefault(k, {})[f"panel{i}"] = round(min(float(np.percentile((np.maximum(bg, l) + 0.05) / (np.minimum(bg, l) + 0.05), 1)) for l in lt), 2)
    report.setdefault("pictures", {})[name] = worst
    for k, img in sims.items():
        im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
        bands = [(im.height - 240, im.height)] + ([(0, 120)] if any(p[1] == 0 for p in plans) else [])
        for j, (y0, y1) in enumerate(bands):
            crop = im.crop((0, y0, im.width, y1))
            label = {"now": "NOW (captured)", "backdrop": "SIMULATED: what shows through dimmed or lightened behind the panel",
                     "level": "SIMULATED: the panel less transparent"}[k]
            caption(crop, f"{label}; worst text contrast {worst[k]}")
            crop.save(os.path.join(out, f"{report['case']}-{name}-{'topbar' if j else 'taskbar'}-{k}.png"))
print(json.dumps(report))
