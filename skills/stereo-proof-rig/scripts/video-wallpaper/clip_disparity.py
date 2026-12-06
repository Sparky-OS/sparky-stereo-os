#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# clip_disparity.py CLIP OUT.json [STEP] [BLOCK] (row 635, the first video wallpapers): the clip's own depth, read from its
# decoded frames: every STEP-th frame (default 30) of a full side-by-side clip, left eye first, is cut into BLOCK-square
# blocks (default 32) of the left eye; each block with texture (grey-level standard deviation of at least 4) is searched along the same rows
# of the right eye from -80 to +80 px by normalised cross-correlation; a block counts when its best match is at least
# 0.9 and clearly better than any match 3 px or more away. Disparity = right eye's position - left eye's, in pixels of
# one eye (positive: behind the screen). Nothing of the clip is changed; FFmpeg decodes it to grey levels.
import json, subprocess, sys
import numpy as np

clip, out = sys.argv[1], sys.argv[2]
step = int(sys.argv[3]) if len(sys.argv) > 3 else 30
probe = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height",
                        "-of", "csv=p=0", clip], check=True, capture_output=True, text=True).stdout.strip().split(",")
w, h = int(probe[0]), int(probe[1])
raw = subprocess.run(["ffmpeg", "-v", "error", "-i", clip, "-vf", f"select=not(mod(n\\,{step}))", "-fps_mode", "passthrough",
                      "-f", "rawvideo", "-pix_fmt", "gray", "-"], check=True, capture_output=True).stdout
frames = np.frombuffer(raw, np.uint8).reshape(-1, h, w).astype(np.float64)
eye = w // 2
B, R = (int(sys.argv[4]) if len(sys.argv) > 4 else 32), 80
per_frame, every = [], []
for i, f in enumerate(frames):
    left, right = f[:, :eye], f[:, eye:]
    found = []
    for y in range(0, h - B + 1, B):
        for x in range(R, eye - B - R + 1, B):
            blk = left[y:y + B, x:x + B]
            sd = blk.std()
            if sd < 4:
                continue
            b = (blk - blk.mean()) / sd
            scores = np.empty(2 * R + 1)
            for k, d in enumerate(range(-R, R + 1)):
                c = right[y:y + B, x + d:x + d + B]
                cs = c.std()
                scores[k] = -1.0 if cs < 1e-6 else float(((c - c.mean()) / cs * b).mean())
            k = int(scores.argmax())
            if scores[k] < 0.9:
                continue
            far = np.concatenate([scores[:max(k - 2, 0)], scores[k + 3:]])
            if far.size and far.max() > scores[k] - 0.05:
                continue
            # sub-pixel: parabola through the best score and its neighbours
            off = 0.0
            if 0 < k < 2 * R:
                a, c0, e = scores[k - 1], scores[k], scores[k + 1]
                den = a - 2 * c0 + e
                off = 0.5 * (a - e) / den if den else 0.0
            found.append(k - R + off)
    arr = np.array(found)
    every.extend(found)
    per_frame.append({"frame": i * step, "blocks": len(found),
                      **({"min": round(float(arr.min()), 2), "median": round(float(np.median(arr)), 2),
                          "max": round(float(arr.max()), 2)} if len(found) else {})})
a = np.array(every)
res = {"clip": clip.rsplit("/", 1)[-1], "block": B, "eye_width": eye, "height": h, "frames_read": len(frames), "step": step,
       "blocks": int(a.size), "per_frame": per_frame}
if a.size:
    res.update({"min": round(float(a.min()), 2), "p1": round(float(np.percentile(a, 1)), 2),
                "median": round(float(np.median(a)), 2), "p99": round(float(np.percentile(a, 99)), 2),
                "max": round(float(a.max()), 2), "below_zero": int((a < -0.5).sum())})
json.dump(res, open(out, "w"), indent=1)
print(json.dumps({k: v for k, v in res.items() if k != "per_frame"}))
