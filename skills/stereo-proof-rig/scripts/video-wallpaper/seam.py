#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# seam.py CLIP [OUT.json]  (row 635, the first video wallpapers): the loop's seam. Decodes every frame (both eyes, full size), measures the mean
# absolute difference of each frame from the one before it, per eye, and the same from the last frame to the first,
# the step a looping player shows at the seam. A seam step inside the spread of ordinary steps is seamless; a step of 0
# means the last frame repeats the first (a held frame at each loop).
import json, subprocess, sys
import numpy as np

clip = sys.argv[1]
probe = json.loads(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-count_frames", "-show_entries",
                                   "stream=width,height,r_frame_rate,nb_read_frames,duration", "-of", "json", clip],
                                  check=True, capture_output=True, text=True).stdout)["streams"][0]
w, h = probe["width"], probe["height"]
p = subprocess.Popen(["ffmpeg", "-v", "error", "-i", clip, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
size = w * h * 3
first = prev = None
steps = {"left": [], "right": []}
n = 0
while True:
    buf = p.stdout.read(size)
    if len(buf) < size:
        break
    f = np.frombuffer(buf, np.uint8).reshape(h, w, 3).astype(np.int16)
    if first is None:
        first = f
    if prev is not None:
        d = np.abs(f - prev)
        steps["left"].append(float(d[:, :w // 2].mean()))
        steps["right"].append(float(d[:, w // 2:].mean()))
    prev = f
    n += 1
p.wait()
seam = np.abs(first - prev)
types = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "frame=pict_type", "-of", "csv=p=0",
                        clip], check=True, capture_output=True, text=True).stdout.split()
keys = [i for i, t in enumerate(types) if t.strip(",") == "I"]
out = {"clip": clip.rsplit("/", 1)[-1], "frames": n, "probe": probe, "keyframes": keys}
for i, eye in enumerate(("left", "right")):
    s = np.array(steps[eye])
    part = seam[:, :w // 2] if i == 0 else seam[:, w // 2:]
    v = float(part.mean())
    out[eye] = {"seam_step": round(v, 4), "steps_median": round(float(np.median(s)), 4), "steps_min": round(float(s.min()), 4),
                "steps_max": round(float(s.max()), 4), "steps_p5_p95": [round(float(np.percentile(s, 5)), 4), round(float(np.percentile(s, 95)), 4)],
                "seam_over_median": round(v / float(np.median(s)), 3), "seam_inside_min_max": bool(s.min() <= v <= s.max()),
                # step i is frame i+1 against frame i; the largest five, with the step into each keyframe
                "largest_steps": [[int(j) + 1, round(float(s[j]), 4)] for j in np.argsort(s)[-5:][::-1]],
                "steps_into_keyframes": [[k, round(float(s[k - 1]), 4)] for k in keys if k > 0]}
text = json.dumps(out, indent=1)
print(text)
if len(sys.argv) > 2:
    open(sys.argv[2], "w").write(text + "\n")
