#!/usr/bin/env python3
"""shape.py [--expect RECT_ASPECT] CAPTURE.png ...: the shown shape of each eye in a capture of Stereo KWin's 1280x800
output (2560 wide while a pair is shown, each eye one half; 1280 wide when the output shows one picture).

For each eye: which view it shows (the fixtures' left eye is red, the right eye blue), the rectangle the picture takes
(the bounding box of the eye's colour and its disc), that rectangle's width over height, and the black disc's width over
height. The fixtures' disc is round only when the eye is shown at its right shape: 1.00 is the right shape, 0.50 an eye
shown at half its width (a half side by side pair today), 2.00 at half its height or twice its width.
--expect gives the predicted shape of the shown picture; the verdict is RIGHT when each eye's disc is round within 3 %
and its rectangle within 3 % of the prediction, else WRONG. One JSON line per capture."""
import json, os, sys
import numpy as np
from PIL import Image

args = sys.argv[1:]
expect = None
if args[:1] == ['--expect']:
    num, _, den = args[1].partition('/')
    expect = float(num) / float(den or 1)
    args = args[2:]


def measure(eye):
    r, g, b = (eye[..., i].astype(int) for i in range(3))
    red = (r > 140) & (g < 90) & (b < 90)
    blue = (b > 140) & (r < 90) & (g < 90)
    label = 'LEFT' if red.sum() > blue.sum() else 'RIGHT'
    colour = red if label == 'LEFT' else blue
    if colour.sum() < 100:
        return {'label': 'NONE'}
    ys, xs = np.nonzero(colour)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    inside = eye[y0:y1, x0:x1].astype(int)
    dark = (inside.max(axis=2) < 50)
    dys, dxs = np.nonzero(dark)
    result = {'label': label, 'rect': [int(x0), int(y0), int(x1 - x0), int(y1 - y0)],
              'rect_aspect': round((x1 - x0) / (y1 - y0), 4)}
    if len(dxs):
        dw, dh = dxs.max() - dxs.min() + 1, dys.max() - dys.min() + 1
        result.update(disc=[int(dw), int(dh)], disc_aspect=round(dw / dh, 4), disc_centre_x=round(float(x0 + dxs.mean()), 2))
    return result


for path in args:
    im = np.array(Image.open(path).convert('RGB'))
    h, w, _ = im.shape
    pair = w >= 2 * h * 1.2
    eyes = [im[:, : w // 2], im[:, w // 2:]] if pair else [im]
    measured = [measure(e) for e in eyes]
    verdict = None
    if expect is not None:
        ok = all(m.get('disc_aspect') and abs(m['disc_aspect'] - 1) <= 0.03 and abs(m['rect_aspect'] / expect - 1) <= 0.03
                 for m in measured)
        verdict = 'RIGHT' if ok else 'WRONG'
    labels = [m['label'] for m in measured]
    order = ('pair L|R' if labels == ['LEFT', 'RIGHT'] else 'pair R|L' if labels == ['RIGHT', 'LEFT']
             else 'pair %s' % '|'.join(labels)) if pair else 'one picture %s' % labels[0]
    disparity = None
    if pair and all('disc_centre_x' in m for m in measured):
        disparity = round(measured[0]['disc_centre_x'] - measured[1]['disc_centre_x'], 2)
    print(json.dumps({'capture': os.path.basename(path), 'size': [w, h], 'shows': order, 'eyes': measured,
                      'disc_shift_left_minus_right': disparity, 'expect_rect_aspect': expect, 'verdict': verdict}))
