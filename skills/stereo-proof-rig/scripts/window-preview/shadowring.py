#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""shadowring.py ROWDIR: the tooltip's drop shadow around each preview on the 3D output (both eyes of hover-s0-e0)
against the same tooltip on the session's 2D output (hover-s1-e0, the stock look there), both cut at KWin's tooltip
frame; the pictures (the layer's rectangles from plasmashell's log, the same place in both tooltips) are left out, so
only the shadow ring around each is compared. Each eye is aligned by the tooltip's own depth (a whole-pixel offset found
on the tooltip's background, within 6 px)."""
import json, re, sys
import numpy as np
from PIL import Image
row = sys.argv[1]
W = 1920
def tip(tag):
    wins = json.load(open('%s/%s-windows.json' % (row, tag)))['windows']
    return [w for w in wins if w.get('tooltip') and not w.get('deleted')][-1]['fg']
rects = sorted({tuple(map(int, m)) for m in re.findall(r'the layer at QRect\((\d+),(\d+) (\d+)x(\d+)\)', open('%s/plasmashell.log' % row).read())})
a = np.asarray(Image.open('%s/hover-s0-e0.png' % row).convert('RGB')).astype(int)
b = np.asarray(Image.open('%s/hover-s1-e0.png' % row).convert('RGB')).astype(int)
t0, t1 = tip('hover-s0-e0'), tip('hover-s1-e0')
x1 = t1[0] - W
ref = b[t1[1]:t1[1] + t1[3], x1:x1 + t1[2]]
mask = np.zeros(ref.shape[:2], bool)
for (x, y, w, h) in rects:
    mask[max(0, y - 12):y + h + 16, max(0, x - 14):x + w + 14] = True
for (x, y, w, h) in rects:
    mask[y:y + h, x:x + w] = False
print('layer rectangles', rects, 'ring px', int(mask.sum()))
for e, eye in enumerate((a[:, :W], a[:, W:])):
    best = None
    for dx in range(-6, 7):
        c = eye[t0[1]:t0[1] + t0[3], t0[0] + dx:t0[0] + dx + t0[2]]
        if c.shape != ref.shape:
            continue
        d = np.abs(c - ref).sum(axis=2)
        n = int(((d > 0) & mask).sum())
        if best is None or n < best[0]:
            best = (n, dx, int(d[mask].max()))
    print('eye %d offset %d: %d of the ring px differ, max level difference %d' % (e, best[1], best[0], best[2]))
