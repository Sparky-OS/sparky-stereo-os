#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# measure.py CLIP CACHE_DIR SHOT.png EYES REGION [OUT.json]  (row 635, the first video wallpapers)
# For each eye of a capture (EYES=2: both eyes side by side, left first; EYES=1: a 2D output), find the clip's frame and
# the horizontal offset that match the captured picture inside REGION (y0,y1,x0,x1 in one eye's pixels), by normalised
# cross-correlation on grey levels (so Qt's and FFmpeg's colour conversions do not matter): every frame at half size
# first, then the best frame at full size with a sub-pixel fit. The offset is where the clip's eye sits in the capture
# (positive: moved right). Disparity = right eye's offset - left eye's (positive: behind the screen). The offset is also
# read on the region's left and right halves: equal halves mean a plain shift, no scaling. EYES=1 also tries the whole
# side-by-side frame squeezed into the screen, which a 2D output must not show.
import json, os, subprocess, sys
import numpy as np
from PIL import Image

clip, cache, shot, eyes = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
y0, y1, x0, x1 = (int(v) for v in sys.argv[5].split(","))
W, H = 1920, 1080  # one eye of the clip


def decode_half():
    os.makedirs(cache, exist_ok=True)
    path = os.path.join(cache, os.path.basename(clip) + ".half.npy")
    if not os.path.exists(path):
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", clip, "-vf", "scale=1920:540:flags=area,format=gray",
                              "-f", "rawvideo", "-"], check=True, capture_output=True).stdout
        np.save(path, np.frombuffer(raw, np.uint8).reshape(-1, 540, 1920))
    return np.load(path, mmap_mode="r")


def decode_full(k):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", clip, "-vf", "select=eq(n\\,%d),format=gray" % k,
                          "-frames:v", "1", "-f", "rawvideo", "-"], check=True, capture_output=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(H, 2 * W).astype(np.float32)


def ncc(a, b):
    a = a - a.mean(); b = b - b.mean()
    return float((a * b).sum() / (np.sqrt((a * a).sum() * (b * b).sum()) + 1e-9))


def best_shift(cap, src, ys, xs, lo, hi):
    """Offsets dx in [lo, hi]: correlate cap[ys, xs] with src[ys, xs - dx]; returns (dx sub-pixel, ncc, curve)."""
    scores = {}
    for dx in range(lo, hi + 1):
        if xs.start - dx < 0 or xs.stop - dx > src.shape[1]:
            continue
        scores[dx] = ncc(cap[ys, xs], src[ys, xs.start - dx:xs.stop - dx])
    d = max(scores, key=scores.get)
    sub = float(d)
    if d - 1 in scores and d + 1 in scores:
        a, b, c = scores[d - 1], scores[d], scores[d + 1]
        den = a - 2 * b + c
        if den < 0:
            sub = d + 0.5 * (a - c) / den
    return sub, scores[d]


frames = decode_half()
img = np.asarray(Image.open(shot).convert("RGB"), np.float32)
grey = img @ np.array([0.2126, 0.7152, 0.0722], np.float32)
capw = grey.shape[1] // eyes
result = {"clip": os.path.basename(clip), "shot": os.path.basename(shot), "capture": list(grey.shape[::-1]),
          "region": [y0, y1, x0, x1], "frames": int(frames.shape[0]), "eyes": {}}
hy, hx = slice(y0 // 2, y1 // 2), slice(x0 // 2, x1 // 2)
sources = {"left": (0, W), "right": (W, 2 * W)}
for e in range(eyes):
    cap = grey[:, e * capw:(e + 1) * capw]
    caph = cap.reshape(H // 2, 2, capw // 2, 2).mean(axis=(1, 3))
    names = ["left", "right"][e:e + 1] if eyes == 2 else ["left", "right"]
    for name in names:
        s0, s1 = sources[name]
        # every frame at half size, offset 0, then the three best frames over offsets of +-24 px half size
        a = caph[hy, hx] - caph[hy, hx].mean()
        a /= np.linalg.norm(a) + 1e-9
        sc = []
        for k in range(frames.shape[0]):
            b = frames[k][hy, s0 // 2 + hx.start:s0 // 2 + hx.stop].astype(np.float32)
            b = b - b.mean()
            sc.append(float((a * b).sum() / (np.linalg.norm(b) + 1e-9)))
        top = sorted(range(len(sc)), key=lambda k: -sc[k])[:3]
        cand = []
        for k in top:
            src = frames[k][:, s0 // 2:s1 // 2].astype(np.float32)
            dx, c = best_shift(caph, src, hy, hx, -24, 24)
            cand.append((c, k, dx))
        c, k, dxh = max(cand)
        full = decode_full(k)[:, s0:s1]
        ys, xs = slice(y0, y1), slice(x0, x1)
        lo, hi = int(round(2 * dxh)) - 4, int(round(2 * dxh)) + 4
        dx, cf = best_shift(cap, full, ys, xs, lo, hi)
        mid = (x0 + x1) // 2
        dxl, cl = best_shift(cap, full, ys, slice(x0, mid), lo, hi)
        dxr, cr = best_shift(cap, full, ys, slice(mid, x1), lo, hi)
        row = {"source_eye": name, "frame": k, "offset_px": round(dx, 2), "ncc": round(cf, 4),
               "offset_left_half": round(dxl, 2), "offset_right_half": round(dxr, 2),
               "ncc_halves": [round(cl, 4), round(cr, 4)], "half_size_best": [round(v, 4) for v in sorted(sc)[-3:]]}
        result["eyes"].setdefault(["left", "right"][e] if eyes == 2 else "2d", []).append(row)
    if eyes == 1:
        # the whole side-by-side frame squeezed into the screen: what a 2D output must not show
        sq = []
        for k in range(frames.shape[0]):
            b = frames[k].reshape(540, 960, 2).mean(axis=2)[hy, hx]
            sq.append(ncc(caph[hy, hx], b))
        result["eyes"]["2d_squeezed_pair_best_ncc"] = round(max(sq), 4)
if eyes == 2:
    l, r = result["eyes"]["left"][0], result["eyes"]["right"][0]
    result["disparity_px"] = round(r["offset_px"] - l["offset_px"], 2)
    result["same_frame"] = l["frame"] == r["frame"]
out = json.dumps(result, indent=1)
print(out)
if len(sys.argv) > 6:
    open(sys.argv[6], "w").write(out + "\n")
