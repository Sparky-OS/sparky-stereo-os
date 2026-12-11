#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# analyze685.py CASE [COLORS]: queue row 685's measures of one login (rig/panel-probe.sh), as JSON on stdout.
# - each panel's alpha, 1 - (white - black)/255 per pixel (the skill's stereo-artwork look-translucency analyze.py), as the
#   median of its drawn background (pixels between 0.03 and 0.97: text and icons are opaque, a floating gap is empty),
#   with no window (free-*) and with a window maximized (max-*); KWin's dock frames give the panel's place;
# - on a 3D output (a capture twice as wide as the output) the same per eye, and how many of the panel's pixels differ
#   between the eyes over the black and the white wallpaper (a panel at the screen's level: none);
# - with COLORS (the Plasma style's colors file): every Foreground of its Window and Button groups against the panel's
#   body (its pixels within 16 levels of the panel's own alpha) over black, over white, and over any wallpaper: the background's luminance lies between the two for each
#   pixel, so the worst case is 1:1 when the text's luminance falls inside that range, else the nearer end (1st percentile
#   over the panel's pixels); and over each pic-* capture, the captured background itself.
import configparser
import json
import os
import sys

import numpy as np
from PIL import Image

case = sys.argv[1]
colors = sys.argv[2] if len(sys.argv) > 2 else None


def load(name):
    p = os.path.join(case, name + ".png")
    return np.asarray(Image.open(p).convert("RGB")).astype(float) if os.path.exists(p) else None


def lum(rgb):
    c = np.asarray(rgb, float) / 255
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return 0.2126 * c[..., 0] + 0.7152 * c[..., 1] + 0.0722 * c[..., 2]


def ratio(a, b):
    return (np.maximum(a, b) + 0.05) / (np.minimum(a, b) + 0.05)


def docks(win):
    p = os.path.join(case, win)
    if not os.path.exists(p):
        return []
    return [w for w in json.load(open(p)) if w.get("dock")]


texts = []
if colors:
    cp = configparser.ConfigParser(interpolation=None)
    cp.optionxform = str
    cp.read(colors)
    for g in ("Window", "Button"):
        sec = f"Colors:{g}"
        for k, v in (cp[sec].items() if sec in cp else []):
            if k.startswith("Foreground") and (g == "Window" or k == "ForegroundNormal"):
                texts.append((f"{g}:{k}", [int(x) for x in v.split(",")[:3]]))

out = {"case": os.path.basename(case.rstrip("/"))}
for state in ("state-start", "state-added", "state-set", "state-end"):
    p = os.path.join(case, state + ".json")
    if os.path.exists(p):
        s = json.load(open(p))
        out[state] = {"panels": s["panels"], "views": s["views"],
                      "update685": "sparky-stereo-panel-translucent.js" in s.get("updates", "")}
free_win = "win-added.json" if os.path.exists(os.path.join(case, "win-added.json")) else "win-start.json"  # a panel added in the session
for mode, win in (("free", free_win), ("max", "win-max.json")):
    black, white = load(f"{mode}-black"), load(f"{mode}-white")
    if black is None or white is None:
        continue
    h, wpx = black.shape[:2]
    out_w = 1920
    eyes = [0, out_w] if wpx == 2 * out_w else [0]
    res = []
    for d in docks(win):
        x, y, w, hh = (int(round(d[k])) for k in ("x", "y", "w", "h"))
        entry = {"frame": [x, y, w, hh], "eyes": []}
        for e in eyes:
            b = black[y:y + hh, e + x:e + x + w]
            wt = white[y:y + hh, e + x:e + x + w]
            alpha = 1 - (wt - b).mean(axis=2) / 255
            bg = (alpha > 0.03) & (alpha < 0.97)
            # a panel drawn opaque has only its soft edges in the band: its own level is the whole frame's median
            whole = float(np.median(alpha))
            ev = {"eye": "left" if e == 0 and len(eyes) == 2 else ("right" if e else "2d"),
                  "alpha8": 255.0 if whole >= 0.97 else (round(float(np.median(alpha[bg])) * 255, 1) if bg.any() else None),
                  "opaque": whole >= 0.97, "alpha8_whole_frame": round(whole * 255, 1),
                  "alpha8_p5_p95": [round(float(np.percentile(alpha[bg], q)) * 255, 1) for q in (5, 95)] if bg.any() else None,
                  "background_px": int(bg.sum()), "over_black": [round(float(v), 1) for v in np.median(b[bg], axis=0)] if bg.any() else None,
                  "over_white": [round(float(v), 1) for v in np.median(wt[bg], axis=0)] if bg.any() else None}
            if texts and bg.any():
                # texts stand on the panel's body: its own level, not the soft edge or shadow of a floating panel
                body = bg & (np.abs(alpha - np.median(alpha[bg])) * 255 <= 16)
                body &= (np.abs(b - np.median(b[body], axis=0)).max(axis=2) <= 12)  # the glass itself, not an icon's or a glyph's edge
                ev["body_px"] = int(body.sum())
                lb, lw = lum(b[body]), lum(wt[body])
                lo, hi = np.minimum(lb, lw), np.maximum(lb, lw)
                ev["texts"] = {}
                for key, rgb in texts:
                    lt = float(lum(rgb))
                    anyw = np.where((lt >= lo) & (lt <= hi), 1.0, np.where(lt < lo, ratio(lo, lt), ratio(hi, lt)))
                    t = {"rgb": rgb, "over_black": round(float(np.percentile(ratio(lb, lt), 1)), 2),
                         "over_white": round(float(np.percentile(ratio(lw, lt), 1)), 2),
                         "over_any": round(float(np.percentile(anyw, 1)), 2)}
                    for pic in sorted(f[4:-4] for f in os.listdir(case) if f.startswith("pic-") and f.endswith(".png")):
                        px = load("pic-" + pic)[y:y + hh, e + x:e + x + w]
                        t["over_" + pic] = round(float(np.percentile(ratio(lum(px[body]), lt), 1)), 2)
                    ev["texts"][key] = t
            entry["eyes"].append(ev)
        if len(eyes) == 2:
            entry["eye_difference_px"] = {
                n: int((np.abs(img[y:y + hh, x:x + w] - img[y:y + hh, out_w + x:out_w + x + w]).max(axis=2) > 2).sum())
                for n, img in (("black", black), ("white", white))}
            entry["panel_px"] = w * hh
            # the panel itself, apart from its shadow and its rounded border's soft edge, through which the shadow and the
            # wallpaper show at their own (sunk) depth: its glass at the panel's own level and colour (as for the texts)
            # and its opaque content (icons, text: alpha 0.9 or more), in the left eye
            bl, wl = black[y:y + hh, x:x + w], white[y:y + hh, x:x + w]
            a_l = 1 - (wl - bl).mean(axis=2) / 255
            band = (a_l > 0.03) & (a_l < 0.97)
            glass = band & (np.abs(a_l - np.median(a_l[band])) * 255 <= 16)
            glass &= np.abs(bl - np.median(bl[glass], axis=0)).max(axis=2) <= 12
            own = glass  # icons and text are left out: a look's 3D icons are drawn per eye with depth of their own
            # the panel's own shift between the eyes: the horizontal offset of the right eye that best matches the left
            # over the black wallpaper, 14 columns kept clear of each end (0 = the panel at the screen's level)
            bb = black[y:y + hh, x:x + w]
            fits = []
            for dx in range(-12, 13):
                if x + dx < 0 or x + w + dx > out_w:
                    continue
                rr = black[y:y + hh, out_w + x + dx:out_w + x + w + dx]
                fits.append((float(np.abs(bb[:, 14:-14] - rr[:, 14:-14]).mean()), dx))
            if fits:
                err, dx = min(fits)
                entry["shift_right_minus_left"] = dx
                entry["shift_error"] = round(err, 2)
            entry["panel_own_px"] = int(own.sum())  # the glass
            entry["eye_difference_own_px"] = {
                n: int(((np.abs(img[y:y + hh, x:x + w] - img[y:y + hh, out_w + x:out_w + x + w]).max(axis=2) > 2) & own).sum())
                for n, img in (("black", black), ("white", white))}
        res.append(entry)
    out[mode] = res
print(json.dumps(out))
