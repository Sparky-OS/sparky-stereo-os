#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""rig-separation-by-size.py ROW: the marked pair's separation on every picture the receiver kept, put in the transmission size the
receiver says it got at that take (flat-headset.log: "the picture is WxH from frame N", N the channel's frame; the take
index of receiver-frames.log stands for it), in the desktop's pixels (panel eye 960, desktop eye 960: 1:1). The bar's centre
is the green-weighted mean column (skill stereo-proof-rig, rig-separation-measure.py's rule). Pictures within 30 takes of a
change are left out."""
import glob, json, os, re, statistics, sys
import numpy as np
row = sys.argv[1]
changes = [(0, None)]
for l in open(os.path.join(row, 'flat-headset.log'), errors='replace'):
    m = re.search(r'the picture is (\d+x\d+) from frame (\d+)', l)
    if m:
        changes.append((int(m[2]), m[1]))
first = re.search(r'HEVC Main (\d+x\d+)', open(os.path.join(row, 'flat-headset.log'), errors='replace').read())
changes[0] = (0, first[1] if first else '?')
def read_ppm(f):
    d = open(f, 'rb').read(); m = re.match(rb'P6\s+(\d+)\s+(\d+)\s+255\s', d)
    w, h = int(m.group(1)), int(m.group(2)); return np.frombuffer(d[m.end():], np.uint8).reshape(h, w, 3)
def centre(eye):
    e = eye.astype(np.float64); weight = np.clip(e[..., 1] - np.maximum(e[..., 0], e[..., 2]) - 60, 0, None)
    rows = np.where(weight.sum(axis=1) > 0)[0]
    if len(rows) < 20:
        return None
    cols = np.arange(e.shape[1]); w = weight[rows]
    return float((w * cols).sum() / w.sum())
phases = {}
for f in glob.glob(os.path.join(row, 'taken-*-frame-*.ppm')):
    take = int(re.search(r'taken-(\d+)-', f).group(1))
    size = None; near = False
    for frame, sz in changes:
        if take >= frame:
            size = sz; near = take - frame < 30 and frame > 0
    if near:
        continue
    px = read_ppm(f); h, w, _ = px.shape
    l, r = centre(px[:, : w // 2]), centre(px[:, w // 2:])
    if l is None or r is None:
        continue
    phases.setdefault(size, []).append(round((l - r) * (960 / (w / 2)), 2))
print(json.dumps({'row': os.path.basename(row), 'changes': changes, 'separationDesktopPixels': {k: {'pictures': len(v), 'median': statistics.median(v), 'min': min(v), 'max': max(v)} for k, v in phases.items()}}))
