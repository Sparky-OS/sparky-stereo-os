#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""[CROP=x,y,w,h] hover.py PROBE_DIR FRAMES_DIR STILL_PNG EYES: which phase of an icon's loop each hover capture shows, in each eye.

PROBE_DIR holds probe.sh's HOVER captures (rest-1, rest-2, hover-1 to hover-6, leave); FRAMES_DIR holds the loop's frames as
PNG (frame-000.png ..., each the two views side by side, left first, no padding: the .loop.jxl as Qt's reader gives it);
STILL_PNG is the published still pair (sTER, the right view at a multiple of 8 columns). EYES is 1 (2D output: the left
view is what shows) or 2 (3D output: the capture is both eyes side by side). For each capture and eye, every frame's
view and the still's view is searched over the crop (CROP, default the panel's right end) on its opaque pixels (or over the
crop's median colour for a soft icon, as match.py does); one JSON line per capture and eye with the best frame (or
"still"), its position and its error. The last line sums up: the phases the hover showed in each eye, whether both eyes
showed the same phase in every capture, and what rest and leave showed. Each line also names the second best match and its
error: the margin says how surely the phase was told apart (neighbouring frames of a slow loop differ little).
"""
import glob
import json
import os
import sys

import numpy as np
import png
from PIL import Image

probe, frames_dir, still_path, eyes = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
crop = [int(v) for v in os.environ.get('CROP', '1500,1030,420,50').split(',')]


def rgba(path):
    w, h, rows, info = png.Reader(filename=path).asRGBA()
    a = np.array([np.array(r, dtype=np.float64) for r in rows]).reshape(h, w, 4)
    return a / 257.0 if info['bitdepth'] == 16 else a


def correlate(image, kernel):
    fh, fw = image.shape[0] + kernel.shape[0], image.shape[1] + kernel.shape[1]
    f = np.fft.rfft2(image, (fh, fw)) * np.conj(np.fft.rfft2(kernel, (fh, fw)))
    return np.fft.irfft2(f, (fh, fw))[:image.shape[0] - kernel.shape[0] + 1, :image.shape[1] - kernel.shape[1] + 1]


def search(view, t):
    mask = (t[..., 3] > 0.98 * 255).astype(np.float64)
    expected = t[..., :3]
    if mask.sum() < 30:
        alpha = t[..., 3:] / 255.0
        bg = np.median(view.reshape(-1, 3), axis=0)
        expected = t[..., :3] * alpha + bg * (1 - alpha)
        mask = (t[..., 3] > 0.3 * 255).astype(np.float64)
    n = mask.sum()
    size_h, size_w = t.shape[:2]
    ssd = np.zeros((view.shape[0] - size_h + 1, view.shape[1] - size_w + 1))
    for c in range(3):
        i = view[..., c]
        tc = expected[..., c] * mask
        ssd += correlate(i * i, mask) - 2 * correlate(i, tc) + (tc * expected[..., c]).sum()
    pos = np.unravel_index(np.argmin(ssd), ssd.shape)
    return float(np.sqrt(max(ssd[pos], 0) / (3 * max(n, 1)))), int(pos[1]) + crop[0], int(pos[0]) + crop[1]


templates = {}
for f in sorted(glob.glob(os.path.join(frames_dir, 'frame-*.png'))):
    a = rgba(f)
    w = a.shape[1] // 2
    templates[os.path.basename(f)[6:9]] = (a[:, :w], a[:, w:])
s = rgba(still_path)
size = s.shape[0]
pad = 7 - ((size - 1) % 8)
templates['still'] = (s[:, :size], s[:, size + pad:size + pad + size])

caps = ['rest-1', 'rest-2'] + ['hover-%d' % k for k in range(1, 7)] + ['leave']
result = {}
for cap in caps:
    path = os.path.join(probe, cap + '.png')
    if not os.path.exists(path):
        continue
    shot = np.asarray(Image.open(path).convert('RGB')).astype(np.float64)
    H, W = shot.shape[:2]
    views = [shot] if eyes == 1 else [shot[:, :W // 2], shot[:, W // 2:]]
    for e, view in enumerate(views):
        v = view[crop[1]:crop[1] + crop[3], crop[0]:crop[0] + crop[2]]
        found = sorted((search(v, left if e == 0 else right) + (name,) for name, (left, right) in templates.items()))
        best, second = found[0], found[1]
        eye = 'flat' if eyes == 1 else ['left', 'right'][e]
        row = {'capture': cap, 'eye': eye, 'best': best[3], 'rms': round(best[0], 2), 'x': best[1], 'y': best[2],
               'second': second[3], 'second_rms': round(second[0], 2)}
        print(json.dumps(row))
        result.setdefault(cap, {})[eye] = row
hover = [c for c in caps if c.startswith('hover-') and c in result]
eye_names = ['flat'] if eyes == 1 else ['left', 'right']
summary = {
    'phases': {e: [result[c][e]['best'] for c in hover] for e in eye_names},
    # the still is the loop's first frame in the published looks, so "still" and "000" are one phase here
    'distinct_phases': {e: len({result[c][e]['best'].replace('still', '000') for c in hover}) for e in eye_names},
    'rest': {e: [result[c][e]['best'] for c in ('rest-1', 'rest-2') if c in result] for e in eye_names},
    'leave': {e: result['leave'][e]['best'] for e in eye_names} if 'leave' in result else None,
    'worst_rms': max(r['rms'] for c in result.values() for r in c.values()),
}
if eyes == 2:
    summary['same_phase_both_eyes'] = all(result[c]['left']['best'].replace('still', '000') == result[c]['right']['best'].replace('still', '000') for c in hover)
    summary['separation_px'] = sorted({result[c]['right']['x'] - result[c]['left']['x'] for c in result})
print(json.dumps({'summary': summary}))
