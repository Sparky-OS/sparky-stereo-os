#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""zm_beside.py CASE_DIR: Zoom on a 3D output with a 2D output right of it (zm-probe.sh's beside-zoom), as JSON.

Each window is found by its flat colour (rig-edge magenta, rig-across cyan: R, B or G, B at least 200 and the third channel at most
70, which nothing else on the rig's desktop has), in the middle half of its rows as the zoom shows them. Its left side is the first
column of that colour in a row, its right side the column after the last one, each the median over the rows, in device pixels.
Where each side should be is the window's client area from KWin's windows (windows-scene.json, logical pixels) taken through the
zoom: a logical x shows at -int(P * (z - 1)) + z * x on the whole desktop (proportional tracking, P the pointer), less the left
side of the output, times the scale; at a fractional scale a side lies on a part of a device pixel (1202 x 1.25 = 1502.5) and a
flat drawing puts it on the whole pixel half up (1503) before the zoom enlarges it, so that is where it is expected.

- On the 2D output (Virtual-1, one picture): each side's offset from that place is the eye shift the output shows there (0 when
  it shows no eye). rig-across's left part comes from the 3D output's area, its right part from the 2D output's own.
- On the 3D output (Virtual-0, the left eye then the right one): each side's offset in each eye, and each side's parallax (left
  eye minus right eye). A window at one level has the same parallax at both sides.
A side that the output does not show (outside it, or under the other window) is left out.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

case = sys.argv[1]
meta = json.load(open(os.path.join(case, 'meta.json')))
scale = float(meta.get('scale', 1))
LW = round(1920 / scale)
EYE = 1920
windows = {w['caption']: w for w in json.load(open(os.path.join(case, 'windows-scene.json')))['windows']
           if w.get('caption') in ('rig-edge', 'rig-across')}
captures = [json.loads(line) for line in open(os.path.join(case, 'captures.jsonl')) if line.strip()]


def mask(img, name):
    r, g, b = (img[..., i].astype(int) for i in range(3))
    if name == 'rig-edge':
        return (r >= 200) & (b >= 200) & (g <= 70)
    return (g >= 200) & (b >= 200) & (r <= 70)


def sides(img, name, rows, cols):
    m = mask(img, name)[rows[0]:rows[1], cols[0]:cols[1]]
    lefts, rights = [], []
    for row in m:
        idx = np.nonzero(row)[0]
        if len(idx):
            lefts.append(cols[0] + idx[0])
            rights.append(cols[0] + idx[-1] + 1)
    if len(lefts) < 4:
        return None
    return float(np.median(lefts)), float(np.median(rights))


result = {'scale': scale, 'captures': []}
for c in captures:
    path = os.path.join(case, c['file'])
    if not os.path.exists(path):
        continue
    img = np.asarray(Image.open(path).convert('RGB'))
    z, (px, py) = c['zoom'], c['pointer']
    out0 = 0 if c['output'] == 'Virtual-0' else LW
    tx = -int(px * (z - 1)) if z != 1 else 0
    ty = -int(py * (z - 1)) if z != 1 else 0
    entry = {'tag': c['tag'], 'output': c['output'], 'zoom': z, 'pointer': [px, py], 'windows': {}}
    for name, w in windows.items():
        x, y, cw, ch = w['cg']
        top, bottom = (ty + z * (y + ch / 4)) * scale, (ty + z * (y + 3 * ch / 4)) * scale
        rows = (max(0, int(top)), min(img.shape[0], int(bottom)))
        if rows[1] - rows[0] < 4:
            continue
        # a side drawn flat lands on the whole device pixel nearest it in the scene's picture (half up), then the zoom moves it
        left = tx * scale + z * np.floor(x * scale + 0.5) - out0 * scale
        right = tx * scale + z * np.floor((x + cw) * scale + 0.5) - out0 * scale
        width = EYE if c['output'] == 'Virtual-0' else img.shape[1]
        expect = {'left': round(left, 2) if 0 < left < width else None, 'right': round(right, 2) if 0 < right < width else None}
        cols = (max(0, int(left) - 80), min(width, int(right) + 80))
        if cols[1] - cols[0] < 4:
            continue
        m = {'expected': expect}
        if c['output'] == 'Virtual-1':
            s = sides(img, name, rows, cols)
            if s:
                m['measured'] = s
                m['offset'] = {k: round(v - expect[k], 2) if expect[k] is not None else None for k, v in zip(('left', 'right'), s)}
        else:
            sl, sr = sides(img[:, :EYE], name, rows, cols), sides(img[:, EYE:], name, rows, cols)
            if sl and sr:
                m['left_eye'], m['right_eye'] = sl, sr
                m['parallax'] = {k: round(sl[i] - sr[i], 2) if expect[k] is not None else None for i, k in enumerate(('left', 'right'))}
                m['offset'] = {k: round((sl[i] + sr[i]) / 2 - expect[k], 2) if expect[k] is not None else None
                               for i, k in enumerate(('left', 'right'))}
        entry['windows'][name] = m
    result['captures'].append(entry)
json.dump(result, sys.stdout, indent=1)
print()
