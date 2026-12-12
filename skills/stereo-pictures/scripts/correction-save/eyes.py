#!/usr/bin/env python3
"""eyes.py CAPTURE.png ...: what each capture shows. A capture of the 1280x800 output is 2560 wide while KWin shows a
pair (each eye 1280 wide) and 1280 wide when everything is flat. For each eye, the mean colour of a box around the
eye's centre (the picture's middle, inside the fixture's labelled colour) and the verdict: LEFT (red), RIGHT (blue),
FLAT-GREEN (the 2D control) or OTHER; "pair L|R" is the correct pair, "pair R|L" the eyes the wrong way round,
"flat X" one picture in both eyes (or a 1280-wide capture). Also the number of differing pixels between the eyes."""
import json, os, sys
import numpy as np
from PIL import Image


def label(mean):
    r, g, b = mean
    if r > 120 and b < 90 and g < 90:
        return 'LEFT'
    if b > 120 and r < 90 and g < 90:
        return 'RIGHT'
    if g > 100 and r < 100 and b < 100:
        return 'FLAT-GREEN'
    return 'OTHER'


for path in sys.argv[1:]:
    im = np.array(Image.open(path).convert('RGB')).astype(int)
    h, w, _ = im.shape
    meta = {}
    side = os.path.splitext(path)[0] + '.json'
    if os.path.exists(side):
        meta = json.load(open(side))
    eyes = [im[:, : w // 2], im[:, w // 2:]] if w >= 2 * h * 1.2 else [im, im]
    labels, means = [], []
    for e in eyes:
        eh, ew, _ = e.shape
        # a box left of the ring, below the text: inside the labelled colour in every fixture at this window size
        box = e[eh // 2 - 20: eh // 2 + 20, ew // 2 - 150: ew // 2 - 110]
        m = box.reshape(-1, 3).mean(0)
        means.append([int(round(v)) for v in m])
        labels.append(label(m))
    diff = int((np.abs(eyes[0] - eyes[1]).sum(2) > 0).sum()) if eyes[0].shape == eyes[1].shape else -1
    if w < 2 * h * 1.2:
        verdict = 'flat %s' % labels[0]
    elif labels == ['LEFT', 'RIGHT']:
        verdict = 'pair L|R'
    elif labels == ['RIGHT', 'LEFT']:
        verdict = 'pair R|L'
    else:
        verdict = 'flat %s' % labels[0] if labels[0] == labels[1] else 'pair %s|%s' % tuple(labels)
    print('%s %dx%d stereo=%s verdict=%s means=%s differing_px=%d' % (os.path.basename(path), w, h, meta.get('stereo'), verdict, means, diff))
