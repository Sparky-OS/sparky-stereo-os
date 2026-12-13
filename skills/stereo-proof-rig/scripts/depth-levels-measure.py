#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""depth-levels-measure.py CAPTURE.png: the separation of each coloured element between the two eyes of a stereo capture.
The capture is both eyes side by side, left eye first (KWin's ScreenShot2 for a split-eye screen). In each eye an element
is the pixels within 40 of its colour in every channel; its place is the middle of the columns where at least 8 of its
pixels stand. The separation is the left eye's place minus the right eye's, in the eye's own pixels: positive is in
front of the screen (popped), negative behind it (sunk). Prints JSON. Row 759, continuation 1."""
import json
import sys

import numpy as np
from PIL import Image

COLOURS = {'below': (0, 0, 255), 'window': (0, 200, 0), 'menu': (255, 0, 0), 'tooltip': (255, 255, 0)}
img = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(int)
h, w, _ = img.shape
eye_w = w // 2
eyes = {'left': img[:, :eye_w], 'right': img[:, eye_w:2 * eye_w]}
out = {'capture': sys.argv[1], 'size': [w, h], 'eye_width': eye_w, 'elements': {}}
for name, rgb in COLOURS.items():
    places = {}
    for side, eye in eyes.items():
        mask = (np.abs(eye - np.array(rgb)) <= 40).all(axis=2)
        cols = np.where(mask.sum(axis=0) >= 8)[0]
        places[side] = None if len(cols) == 0 else {'first': int(cols[0]), 'last': int(cols[-1]),
                                                    'middle': (int(cols[0]) + int(cols[-1])) / 2, 'pixels': int(mask.sum())}
    if places['left'] and places['right']:
        out['elements'][name] = {'separation': places['left']['middle'] - places['right']['middle'],
                                 'left': places['left'], 'right': places['right']}
    else:
        out['elements'][name] = {'separation': None, 'left': places['left'], 'right': places['right']}
print(json.dumps(out))
