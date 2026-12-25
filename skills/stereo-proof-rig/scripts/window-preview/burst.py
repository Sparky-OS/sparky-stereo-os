#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""burst.py ROWDIR NAME BEFORE AFTER [W]: judge the consecutive frames output-frame's burst mode kept (NAME-000.ppm ...,
NAME.json) of Virtual-0, around an action, in a session with a plain magenta wallpaper (WALLPAPER=255,0,255).

The tooltip's frame comes from KWin's window list of the captures BEFORE and AFTER (scenarios.sh's cap): the union of
the tooltips of both, in device pixels (SCALE). Per frame and per eye (a frame twice as wide as W is the pair of the
3D output, left eye first):
  present   the tooltip is on screen: a band 6 to 12 px inside its frame is mostly not magenta
  magenta   pixels inside the frame (shrunk by 6 px, past its rounded corners) that are the wallpaper's magenta: the
            desktop seen through the tooltip, which is the hole without its layer (the fault this row looks for)
  eyes      the mean absolute difference between the eyes inside the frame: 0 when the tooltip is wholly flat,
            above 0 when a preview shows a 3D window in depth
  fade      how far the tooltip's own band (the present band) is from its most opaque colour in the burst, mean
            levels: KWin fades a tooltip in and out, and while it fades the wallpaper shows through all of it
  inside    of the magenta pixels, those inside the preview pictures (PICTURES="x,y,w,h;..." in the tooltip's logical
            coordinates, from the layer lines of plasmashell's log; scaled by SCALE)
A fault is an eye-frame with magenta while the tooltip is opaque (fade at most 2 levels): a hole without its layer.
Magenta while the whole tooltip fades is KWin's fade, said apart.
Prints one line per frame and a verdict line; writes NAME-burst.json.
"""
import json, os, sys
import numpy as np
from PIL import Image

row, name, before, after = sys.argv[1:5]
W = int(sys.argv[5]) if len(sys.argv) > 5 else 1920
SCALE = float(os.environ.get("SCALE", "1"))
meta = json.load(open(os.path.join(row, name + ".json")))
cx, cy = meta["crop"][0], meta["crop"][1]


def tooltip(tag):
    wins = json.load(open(os.path.join(row, tag + "-windows.json")))["windows"] or []
    tips = [w for w in wins if w.get("tooltip") and not w.get("deleted")]
    if not tips:
        return None
    x, y, w, h = tips[-1]["fg"]
    return [round(v * SCALE) for v in (x, y, w, h)]


frames = [t for t in (tooltip(before), tooltip(after)) if t]
if not frames:
    print("no tooltip in %s or %s" % (before, after))
    sys.exit(1)
x0 = min(f[0] for f in frames); y0 = min(f[1] for f in frames)
x1 = max(f[0] + f[2] for f in frames); y1 = max(f[1] + f[3] for f in frames)
# the frame both tooltips share, for the "present" band
sx0 = max(f[0] for f in frames); sy0 = max(f[1] for f in frames)
sx1 = min(f[0] + f[2] for f in frames); sy1 = min(f[1] + f[3] for f in frames)


def magenta(a):
    # the wallpaper exactly (within 3 levels): the hole shows it unblended, and the test windows' hashed texture,
    # scaled into a preview, practically never lands on it
    a = a.astype(int)
    return (a[..., 0] >= 252) & (a[..., 1] <= 3) & (a[..., 2] >= 252)


pictures = [[float(v) for v in p.split(",")] for p in os.environ.get("PICTURES", "").split(";") if p]
tips = [t for t in (tooltip(before), tooltip(after)) if t]
ox, oy = tips[-1][0], tips[-1][1]
inside_mask = None
out = []
bad = 0
fading = 0
for i in range(meta["kept"]):
    img = np.asarray(Image.open(os.path.join(row, "%s-%03d.ppm" % (name, i))).convert("RGB"))
    stereo = meta["width"] == 2 * W
    eyes = [img[:, :W - cx], img[:, W - cx:]] if stereo else [img]
    rec = {"frame": i, "t_ms": round((meta["when_us"][i] - meta["when_us"][0]) / 1000, 1), "eyes": []}
    for eye in eyes:
        def sub(a, b, c, d):
            return eye[max(0, b - cy):max(0, d - cy), max(0, a):max(0, c)]
        inner = sub(sx0 + 6, sy0 + 6, sx1 - 6, sy1 - 6)
        ring = np.concatenate([sub(sx0 + 6, sy0 + 6, sx1 - 6, sy0 + 12).reshape(-1, 3), sub(sx0 + 6, sy1 - 12, sx1 - 6, sy1 - 6).reshape(-1, 3)])
        present = bool(ring.size and magenta(ring).mean() < 0.5)
        whole = sub(x0 + 6, y0 + 6, x1 - 6, y1 - 6)
        mm = magenta(whole) if present else np.zeros(whole.shape[:2], bool)
        m = int(mm.sum())
        ins = 0
        for (px, py, pw, ph) in pictures:
            a0 = round(ox + px * SCALE) - (x0 + 6); b0 = round(oy + py * SCALE) - max(y0 + 6, cy)
            ins += int(mm[max(0, b0):max(0, b0 + round(ph * SCALE)), max(0, a0):max(0, a0 + round(pw * SCALE))].sum())
        rec["eyes"].append({"present": present, "magenta": m, "inside": ins, "ring": ring.mean(axis=0).tolist() if ring.size else None})
    if stereo:
        a = eyes[0][max(0, y0 - cy):y1 - cy, x0:x1].astype(int)
        b = eyes[1][max(0, y0 - cy):y1 - cy, x0:x1].astype(int)
        rec["eyes_diff"] = round(float(np.abs(a - b).mean()), 2)
    out.append(rec)
# the tooltip's most opaque band colour of the burst: the shown band farthest from the wallpaper's magenta
rings = [q["ring"] for r in out for q in r["eyes"] if q["present"] and q["ring"]]
steady = max(rings, key=lambda c: abs(c[0] - 255) + abs(c[1]) + abs(c[2] - 255)) if rings else None
for r in out:
    for q in r["eyes"]:
        q["fade"] = round(float(np.mean(np.abs(np.array(q["ring"]) - np.array(steady)))), 2) if q["present"] and steady else None
        if q["present"] and q["magenta"]:
            if q["fade"] is not None and q["fade"] <= 2:
                bad += 1
            else:
                fading += 1
        q.pop("ring", None)
json.dump({"tooltip_union": [x0, y0, x1 - x0, y1 - y0], "frames": out, "frames_with_desktop_through": bad, "frames_magenta_while_fading": fading}, open(os.path.join(row, name + "-burst.json"), "w"), indent=1)
for r in out:
    print("%03d %7.1f ms %s%s" % (r["frame"], r["t_ms"], " ".join("eye%d %s magenta=%d inside=%d fade=%s" % (e, "shown" if q["present"] else "none", q["magenta"], q["inside"], q["fade"]) for e, q in enumerate(r["eyes"])),
                                  " eyes_diff=%.2f" % r["eyes_diff"] if "eyes_diff" in r else ""))
print("VERDICT %s %s: %d frames kept, %d eye-frames with the desktop seen through an opaque tooltip (a hole without its layer), %d with magenta while the tooltip fades" % ("PASS" if bad == 0 else "FAIL", name, len(out), bad, fading))
