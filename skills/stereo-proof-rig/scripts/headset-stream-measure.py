#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""headset-stream-measure.py ROW CONTENT.png PAN [--skip N] [--eye-width W]

The artifact measure Daniel accepted (2026-12-04), on the pictures a rig row's receiver really decoded: each picture is cut
into blocks of 16x16 pixels; a block counts when some pixel's brightness (BT.709 luma of the 8-bit picture) is off from the
source by more than 10 steps of 255; the figure is the share of such blocks.

ROW holds the receiver's kept pictures, taken-T-frame-L-R.ppm (rig-session --dump-every). The source of each is rebuilt
from the frame number L the receiver read in the picture: the rig picture draws CONTENT one pixel on one view pixel, moved
left by PAN pixels a frame and wrapped, on the background 20,24,28, with the four frame-number blocks over it
(Fixture.cpp). The left eye (the first EYE-WIDTH columns, default half the picture) is compared with that source.
Pictures whose two eyes read different numbers, and the first SKIP frames (default 120, the stream's first two seconds),
are left out. Prints one JSON object: the share at 6, 10 and 16 steps per picture and their summary, and the alignment
found (the shift of the decoded eye against the source with the smallest difference; 0,0 when the rig draws 1:1)."""
import argparse, glob, json, os, re, statistics
import numpy as np
from PIL import Image

p = argparse.ArgumentParser()
p.add_argument('row'); p.add_argument('content'); p.add_argument('pan', type=int)
p.add_argument('--skip', type=int, default=120); p.add_argument('--eye-width', type=int, default=0)
a = p.parse_args()
content = np.asarray(Image.open(a.content).convert('RGB'))
ch, cw = content.shape[:2]

def luma(x):
    x = x.astype(np.float32)
    return 0.2126 * x[..., 0] + 0.7152 * x[..., 1] + 0.0722 * x[..., 2]

def source(n, w, h):
    view = np.empty((h, w, 3), np.uint8); view[:] = (20, 24, 28)
    cols = (np.arange(w) + n * a.pan) % cw
    view[:min(h, ch)] = content[:min(h, ch)][:, cols]
    side = h // 10
    for i in range(4):
        level = ((n >> (3 * i)) & 7) * 36
        x0, y0 = side // 2 + i * side * 3 // 2, side // 2
        view[y0:y0 + side, x0:x0 + side] = level
    return view

def shares(d):
    bh, bw = d.shape[0] // 16, d.shape[1] // 16
    blocks = d[:bh * 16, :bw * 16].reshape(bh, 16, bw, 16).max(axis=(1, 3))
    return [round(float((blocks > t).mean() * 100), 2) for t in (6, 10, 16)], bh * bw

rows, shift = [], None
for path in sorted(glob.glob(os.path.join(a.row, 'taken-*-frame-*-*.ppm')), key=lambda s: int(re.search(r'taken-(\d+)', s).group(1))):
    taken, left, right = map(int, re.search(r'taken-(\d+)-frame-(-?\d+)-(-?\d+)\.ppm$', path).groups())
    if left != right or left < a.skip:
        continue
    picture = np.asarray(Image.open(path).convert('RGB'))
    w = a.eye_width or picture.shape[1] // 2
    eye = luma(picture[:, :w]); src = luma(source(left, w, picture.shape[0]))
    if shift is None:
        # The rig draws the view 1:1; a shift here would mean the window was placed or scaled differently.
        best = None
        for dy in range(-3, 4):
            for dx in range(-3, 4):
                e = np.abs(np.roll(src, (dy, dx), axis=(0, 1))[8:-8, 8:-8] - eye[8:-8, 8:-8]).mean()
                if best is None or e < best[0]:
                    best = (float(e), dx, dy)
        shift = {'dx': best[1], 'dy': best[2], 'meanAbsLuma': round(best[0], 2)}
    s, blocks = shares(np.abs(eye - src))
    rows.append({'taken': taken, 'frame': left, 'share6': s[0], 'share10': s[1], 'share16': s[2]})
summary = {}
if rows:
    for k in ('share6', 'share10', 'share16'):
        v = sorted(r[k] for r in rows)
        summary[k] = {'median': round(statistics.median(v), 2), 'mean': round(statistics.mean(v), 2),
                      'p90': v[min(len(v) - 1, int(len(v) * 0.9))], 'max': v[-1]}
print(json.dumps({'row': os.path.basename(os.path.normpath(a.row)), 'content': os.path.basename(a.content), 'pan': a.pan,
                  'pictures': len(rows), 'blocksPerPicture': blocks if rows else 0, 'alignment': shift,
                  'summary': summary, 'perPicture': rows}))
