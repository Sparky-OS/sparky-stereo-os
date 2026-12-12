#!/usr/bin/env python3
"""measure.py CAPTURE.png NAME:x,y,w,h [NAME:x,y,w,h ...]: the disparity of each rectangle of a ScreenShot2 pair.

The capture holds both eyes side by side, left eye first, each at the output's size. For each rectangle (output
coordinates, already shrunk inside the element so that nothing around it is matched), the horizontal shift s that
makes the left eye's pixels L(x) equal the right eye's R(x - s) is searched on the same rows: whole pixels from -16 to
16 first, then in steps of 0.005 px around the best with the right eye interpolated linearly. s is left minus right,
positive in front of the screen (Stereo KWin moves the left eye's picture right for a popped surface). The swapped
reading (the eyes exchanged) must give -s: it is printed beside. The residual is the mean absolute difference at s,
in levels of 255, next to the best whole-pixel residual of a shift two pixels away (a real match stands out).
Prints one JSON line per rectangle."""
import json
import sys

import numpy as np
from PIL import Image


def grey(a):
    return a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114


def shifted(row_block, s):
    # row_block sampled at x - s, linear interpolation along x; columns that fall outside are NaN
    w = row_block.shape[1]
    xs = np.arange(w) - s
    x0 = np.floor(xs).astype(int)
    f = xs - x0
    valid = (x0 >= 0) & (x0 + 1 < w)
    out = np.full(row_block.shape, np.nan)
    a = row_block[:, np.clip(x0, 0, w - 1)]
    b = row_block[:, np.clip(x0 + 1, 0, w - 1)]
    out[:, valid] = (a * (1 - f) + b * f)[:, valid]
    return out


def match(L, R, x, y, w, h, pad=20):
    # the right eye's rows with a margin, so that shifts up to pad stay inside what was read
    Lb = L[y:y + h, x:x + w]
    Rb = R[y:y + h, x - pad:x + w + pad]

    def err(s):
        r = shifted(Rb, s)[:, pad:pad + w]
        d = np.abs(Lb - r)
        return float(np.nanmean(d))

    whole = {s: err(s) for s in range(-16, 17)}
    best = min(whole, key=whole.get)
    fine = np.arange(best - 1.0, best + 1.0 + 1e-9, 0.005)
    errs = [err(s) for s in fine]
    i = int(np.argmin(errs))
    others = [whole[s] for s in whole if abs(s - best) >= 2]
    return float(fine[i]), errs[i], min(others)


im = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(float)
H, W2, _ = im.shape
W = W2 // 2
L, R = grey(im[:, :W]), grey(im[:, W:])
for spec in sys.argv[2:]:
    name, box = spec.split(':')
    x, y, w, h = (int(round(float(v))) for v in box.split(','))
    s, e, e2 = match(L, R, x, y, w, h)
    ss, se, _ = match(R, L, x, y, w, h)
    print(json.dumps({'element': name, 'rect': [x, y, w, h], 'disparity': round(s, 3), 'residual': round(e, 3),
                      'residual_two_px_away': round(e2, 3), 'swapped_reading': round(ss, 3)}))
