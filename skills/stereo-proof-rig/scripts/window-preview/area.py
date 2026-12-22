# SPDX-License-Identifier: MIT
# area.py ROWDIR CAPTURE: for each preview analyze.py found in a stereo capture, the pixels where the two eyes differ
# (any channel by more than 8 after the preview frame's own shift between the eyes), counted outside the 3D region of
# the window (dilated by 2 px for the scaling) and inside it, and the horizontal shift that best matches the eyes
# inside the region alone (steps of 0.25 px, linear interpolation, same rows). Regions, from wpclient.c: the 2D program
# none, the area window x 1/8..7/8 and y 1/6..5/6 of the window, the whole-window program all of it.
import json, sys
import numpy as np
from PIL import Image
d, cap = sys.argv[1:3]
an = [a for a in json.load(open(f'{d}/analysis.json')) if a['capture'] == cap][0]
im = np.asarray(Image.open(f'{d}/{cap}.png').convert('RGB')).astype(float)
eye_w = im.shape[1] // 2
L_img, R_img = im[:, :eye_w], im[:, eye_w:]
regions = {0: None, 1: (1 / 8, 1 / 6, 7 / 8, 5 / 6), 2: (0, 0, 1, 1)}
out = []
for p in an['previews']:
    (lx0, ly0, lx1, ly1), (rx0, ry0, rx1, ry1) = p['eyes'][0]['box'], p['eyes'][1]['box']
    L = L_img[ly0:ly1, lx0:lx1]; R = R_img[ry0:ry1, rx0:rx1]
    h, w = L.shape[:2]
    diff = np.abs(L - R).max(axis=2) > 8
    reg = regions[p['index']]
    inside = np.zeros((h, w), bool)
    if reg:
        x0, y0, x1, y1 = int(reg[0] * w) - 2, int(reg[1] * h) - 2, int(np.ceil(reg[2] * w)) + 2, int(np.ceil(reg[3] * h)) + 2
        inside[max(y0, 0):y1, max(x0, 0):x1] = True
    row = {'index': p['index'], 'size': [w, h], 'differ_outside': int((diff & ~inside).sum()), 'differ_inside': int((diff & inside).sum())}
    if reg:
        # the region itself, shrunk by 3 px, matched along the rows
        x0, y0, x1, y1 = int(reg[0] * w) + 3, int(reg[1] * h) + 3, int(reg[2] * w) - 3, int(reg[3] * h) - 3
        best = None
        for s in np.arange(-15, 15.001, 0.25):
            xs = np.arange(x0 + 16, x1 - 16)
            src = xs + s; i0 = np.floor(src).astype(int); f = (src - i0)[None, :, None]
            Rs = R[y0:y1, i0] * (1 - f) + R[y0:y1, i0 + 1] * f
            err = np.abs(L[y0:y1, xs] - Rs).mean()
            if best is None or err < best[1]:
                best = (float(s), float(err))
        row['shift_inside'] = best[0]; row['error'] = round(best[1], 2)
        row['predicted'] = round(-24 * w / 640, 2)
    out.append(row)
print(cap, json.dumps(out))
