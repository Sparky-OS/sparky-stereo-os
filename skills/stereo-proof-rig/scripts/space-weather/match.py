#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""[CROP=x,y,w,h] match.py SCREEN.png THEME_DIR EYES [NAMES...]: which published weather icon a capture shows, and where, in each eye.

THEME_DIR is one look's folder of the installed weather icons (/usr/share/icons/sparky-weather-real); EYES is 1 for a 2D
output (the capture is the screen) or 2 for a 3D output (the capture is both eyes side by side, left first). For every
name and native size, each eye's own picture of the published pair is searched over the eye's capture on its opaque
pixels only (alpha above 0.98: the background behind a translucent edge does not count); the error is the root mean
square over those pixels in 8-bit steps, found for every position at once with FFT correlations. One JSON line per
name, size and eye with the best position and error; the last line names the best match of each eye. An icon whose
eyes are found at the same position as its published pair's own eyes, each with an error of about 1, is that pair on
the screen with its separation unchanged.
"""
import json
import sys

import numpy as np
import png
from PIL import Image

screen_path, theme, eyes = sys.argv[1], sys.argv[2], int(sys.argv[3])
names = sys.argv[4:] or ['weather-aurora', 'weather-clear-night', 'weather-clear', 'weather-clouds-night']
SIZES = [16, 22, 24, 32, 48, 64, 128]
shot = np.asarray(Image.open(screen_path).convert('RGB')).astype(np.float64)
H, W = shot.shape[:2]
views = [shot] if eyes == 1 else [shot[:, :W // 2], shot[:, W // 2:]]
# CROP=x,y,w,h: search only that rectangle of each eye (a widget's geometry); positions stay the eye's own
import os
crop = [int(v) for v in os.environ['CROP'].split(',')] if os.environ.get('CROP') else None
if crop:
    cx, cy, cw, ch = crop
    views = [v[cy:cy + ch, cx:cx + cw] for v in views]


def pair(name, size):
    path = '%s/stereo/%dx%d/status/%s.png' % (theme, size, size, name)
    w, h, rows, info = png.Reader(filename=path).asRGBA()
    a = np.array([np.array(r, dtype=np.float64) for r in rows]).reshape(h, w, 4)
    a /= 257.0 if info['bitdepth'] == 16 else 1.0
    pad = 7 - ((size - 1) % 8)  # sTER: the right view starts at a multiple of 8 columns (22 px: 2)
    return a[:, :size], a[:, size + pad:size + pad + size]


def correlate(image, kernel):
    # correlation of image with kernel, valid positions only
    fh, fw = image.shape[0] + kernel.shape[0], image.shape[1] + kernel.shape[1]
    f = np.fft.rfft2(image, (fh, fw)) * np.conj(np.fft.rfft2(kernel, (fh, fw)))
    return np.fft.irfft2(f, (fh, fw))[:image.shape[0] - kernel.shape[0] + 1, :image.shape[1] - kernel.shape[1] + 1]


best = [None] * len(views)
for name in names:
    for size in SIZES:
        try:
            left, right = pair(name, size)
        except OSError:
            continue
        for e, view in enumerate(views):
            t = left if e == 0 else right
            if size > view.shape[0] or size > view.shape[1]:
                continue
            mask = (t[..., 3] > 0.98 * 255).astype(np.float64)
            expected = t[..., :3]
            how = 'opaque'
            if mask.sum() < 30:
                # a soft, thin icon (the Photoreal look's small night icons have no opaque pixel): composite it over the
                # region's median colour (a panel is uniform) and compare where it covers more than 30 %
                alpha = t[..., 3:] / 255.0
                bg = np.median(view.reshape(-1, 3), axis=0)
                expected = t[..., :3] * alpha + bg * (1 - alpha)
                mask = (t[..., 3] > 0.3 * 255).astype(np.float64)
                how = 'over-median'
            n = mask.sum()
            if n < 4:
                continue
            ssd = np.zeros((view.shape[0] - size + 1, view.shape[1] - size + 1))
            for c in range(3):
                i = view[..., c]
                tc = expected[..., c] * mask
                ssd += correlate(i * i, mask) - 2 * correlate(i, tc) + (tc * expected[..., c]).sum()
            pos = np.unravel_index(np.argmin(ssd), ssd.shape)
            rms = float(np.sqrt(max(ssd[pos], 0) / (3 * n)))
            row = {'name': name, 'size': size, 'eye': ['left', 'right'][e] if eyes == 2 else 'flat',
                   'x': int(pos[1]) + (crop[0] if crop else 0), 'y': int(pos[0]) + (crop[1] if crop else 0),
                   'rms': round(rms, 2), 'pixels': int(n), 'compared': how}
            print(json.dumps(row))
            if best[e] is None or rms < best[e]['rms']:
                best[e] = row
print(json.dumps({'best': best}))
