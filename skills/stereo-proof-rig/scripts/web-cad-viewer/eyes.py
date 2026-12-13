#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# eyes.py PAIR.png X0,Y0,X1,Y1 [--skip X0,Y0,X1,Y1 ...] [--map OUT.png] [--json OUT.json] [--ui X0,Y0,X1,Y1]
#         [--max-vertical V]
# A full side by side capture (left eye first): inside the rectangle (left eye's pixels), the pixels that differ between
# the eyes, and a block match of the left eye in the right eye along the same row (normalised cross correlation of
# 15x15 blocks on an 8 px grid, shifts -24..+24 px (MAXS in the environment), parabola for the sub pixel; a block counts when its texture is
# enough, its peak is above 0.9 and higher than any peak 3 px or more away by 0.03). Disparity is right minus left
# (positive behind the screen, negative in front, 0 at the screen), in output pixels. The vertical shift of each
# counted block is searched on its own (-3..+3 rows at the block's horizontal shift). --max-vertical V leaves out the
# blocks whose vertical shift is V px or more (a block that reached the vertical search's bound of 3 is a false match on a
# repeated pattern, such as a profile's evenly spaced grooves, not a vertical disparity), and says how many.
import json, sys
import numpy as np
from PIL import Image

def parse(r): return [int(v) for v in r.split(",")]
args = sys.argv[1:]
pair = np.asarray(Image.open(args[0]).convert("RGB")).astype(np.float32)
x0, y0, x1, y1 = parse(args[1])
skips, mapout, jsonout, ui, maxv, i = [], None, None, None, None, 2
while i < len(args):
    if args[i] == "--skip": skips.append(parse(args[i + 1])); i += 2
    elif args[i] == "--map": mapout = args[i + 1]; i += 2
    elif args[i] == "--json": jsonout = args[i + 1]; i += 2
    elif args[i] == "--ui": ui = parse(args[i + 1]); i += 2
    elif args[i] == "--max-vertical": maxv = float(args[i + 1]); i += 2
    else: raise SystemExit("unknown " + args[i])
w = pair.shape[1] // 2
L, R = pair[:, :w], pair[:, w:]
gL = L @ np.array([0.299, 0.587, 0.114], np.float32); gR = R @ np.array([0.299, 0.587, 0.114], np.float32)
diff = np.abs(L - R).max(axis=2)
reg = np.zeros(diff.shape, bool); reg[y0:y1, x0:x1] = True
for s in skips: reg[s[1]:s[3], s[0]:s[2]] = False
import os
B, S, MAXS = 7, 8, int(os.environ.get("MAXS", "24"))
res = []
for cy in range(y0 + B + 3, y1 - B - 3, S):
    for cx in range(x0 + B + MAXS, x1 - B - MAXS, S):
        if not reg[cy, cx]: continue
        blk = gL[cy - B:cy + B + 1, cx - B:cx + B + 1]
        sd = blk.std()
        if sd < 6: continue
        b = (blk - blk.mean()) / sd
        sc = []
        for d in range(-MAXS, MAXS + 1):
            c = gR[cy - B:cy + B + 1, cx - B + d:cx + B + 1 + d]
            cs = c.std()
            sc.append(-1.0 if cs < 1e-3 else float(((c - c.mean()) / cs * b).mean()))
        sc = np.array(sc); k = int(sc.argmax()); peak = sc[k]
        if peak < 0.9 or k in (0, len(sc) - 1): continue
        far = np.concatenate([sc[:max(0, k - 2)], sc[k + 3:]])
        if far.size and far.max() > peak - 0.03: continue
        a, bb, c = sc[k - 1], sc[k], sc[k + 1]; den = a - 2 * bb + c
        sub = 0.5 * (a - c) / den if den != 0 else 0.0
        d = k - MAXS + sub
        # vertical: the same block at the integer horizontal shift, rows -3..+3
        vs = []
        di = int(round(d))
        for dy in range(-3, 4):
            c2 = gR[cy - B + dy:cy + B + 1 + dy, cx - B + di:cx + B + 1 + di]; cs = c2.std()
            vs.append(-1.0 if cs < 1e-3 else float(((c2 - c2.mean()) / cs * b).mean()))
        vs = np.array(vs); kv = int(vs.argmax())
        subv = 0.0
        if 0 < kv < 6:
            a, bb, c = vs[kv - 1], vs[kv], vs[kv + 1]; den = a - 2 * bb + c
            subv = 0.5 * (a - c) / den if den != 0 else 0.0
        res.append((cx, cy, d, kv - 3 + subv, peak))
out = {"pair": args[0], "region": [x0, y0, x1, y1], "skips": skips,
       "pixels_differing_in_region": int((diff[reg] > 8).sum()), "pixels_in_region": int(reg.sum())}
outside = ~reg; outside[:, :] = True; outside[y0:y1, x0:x1] = False
out["pixels_differing_outside_rect"] = int((diff[outside] > 8).sum())
if ui:
    # the page's interface: inside the --ui rectangle, outside the 3D view's rectangle
    m = np.zeros(diff.shape, bool); m[ui[1]:ui[3], ui[0]:ui[2]] = True; m[y0:y1, x0:x1] = False
    out["ui_rect"] = ui; out["ui_pixels"] = int(m.sum()); out["ui_pixels_differing"] = int((diff[m] > 8).sum())
if maxv is not None:
    kept = [r for r in res if abs(r[3]) < maxv]
    out["left_out_vertical"] = len(res) - len(kept)
    res = kept
if res:
    a = np.array(res)
    d = a[:, 2]; v = a[:, 3]
    out.update({"blocks": int(len(a)), "disparity_px": {"min": round(float(d.min()), 2), "p1": round(float(np.percentile(d, 1)), 2),
        "p2": round(float(np.percentile(d, 2)), 2), "median": round(float(np.median(d)), 2), "p98": round(float(np.percentile(d, 98)), 2),
        "p99": round(float(np.percentile(d, 99)), 2), "max": round(float(d.max()), 2)},
        "share_within_half_px_of_screen": round(float((np.abs(d) <= 0.5).mean()), 3),
        "vertical_px": {"median": round(float(np.median(v)), 3), "mean_abs": round(float(np.abs(v).mean()), 3), "share_within_0.5": round(float((np.abs(v) <= 0.5).mean()), 3)}})
    hist, edges = np.histogram(d, bins=np.arange(-12.5, 13.0, 1.0))
    out["histogram_1px"] = {"%+d" % int(round((edges[j] + edges[j + 1]) / 2)): int(hist[j]) for j in range(len(hist)) if hist[j]}
    if mapout:
        img = (L * 0.35).astype(np.uint8).copy()
        for cx, cy, dd, vv, pk in res:
            t = max(-1.0, min(1.0, dd / 6.0))
            col = (int(255 * max(0, -t)), int(255 * (1 - abs(t))), int(255 * max(0, t)))   # red in front, green at the screen, blue behind
            img[int(cy) - 3:int(cy) + 4, int(cx) - 3:int(cx) + 4] = col
        Image.fromarray(img).save(mapout)
    if jsonout:
        json.dump({"summary": out, "blocks": [[int(r[0]), int(r[1]), round(r[2], 3), round(r[3], 3), round(r[4], 3)] for r in res]}, open(jsonout, "w"))
print(json.dumps(out, indent=1))
