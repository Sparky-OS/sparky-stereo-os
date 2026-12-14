#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""levels.py CASE_DIR [CAPTURE]: the separation between the eyes of each element of one rig case (row 822), as JSON.

The capture is ScreenShot2's picture of a 3D output, both eyes side by side, left eye first, in device pixels. The separation
is an element's place in the left eye minus its place in the right eye: positive in front of the screen, negative behind it.
- A flat-colour element of the rig (windows, menu, sub-menu, tooltip, the caption's mark) is the first column where at least
  8 pixels of its colour stand within its own rows, in each eye; its left edge, which nothing covers in the cases.
- Plasma's own elements (the wallpaper, the panel, a notification, the on-screen display, the lock screen) carry no flat colour:
  their separation is the shift d (from -30 to 30) for which the left eye's region equals the right eye's region moved by d
  best, by the mean absolute difference over the region; the residual at d and at 0 are printed beside it.
Regions come from KWin's own frame of the window (windows.json, logical pixels times the output's scale)."""
import json
import os
import sys

import numpy as np
from PIL import Image

case = sys.argv[1]
capture = sys.argv[2] if len(sys.argv) > 2 else os.path.join(case, 'probe-1.png')
meta = json.load(open(os.path.join(case, 'meta.json')))
scale = float(meta.get('scale', 1))
img = np.asarray(Image.open(capture).convert('RGB')).astype(int)
h, w, _ = img.shape
eye_w = w // 2
stereo = meta.get('mode', '3d') == '3d'
left, right = img[:, :eye_w], img[:, eye_w:2 * eye_w]
try:
    windows = json.load(open(os.path.join(case, 'windows.json')))['windows'] or []
except (OSError, ValueError, KeyError):
    windows = []

COLOURS = {
    'inactive-1': (0, 0, 255), 'inactive-2': (255, 140, 0), 'active': (0, 200, 0),
    'caption-mark': (220, 0, 220), 'menu': (255, 0, 0), 'sub-menu': (0, 220, 220), 'tooltip': (255, 255, 0),
}


def device(rect):
    x, y, ww, hh = rect
    return [int(round(x * scale)), int(round(y * scale)), int(round(ww * scale)), int(round(hh * scale))]


def first_column(eye, rgb, rows):
    mask = (np.abs(eye[rows[0]:rows[1]] - np.array(rgb)) <= 12).all(axis=2)
    cols = np.where(mask.sum(axis=0) >= 8)[0]
    return (int(cols[0]), int(mask.sum())) if len(cols) else (None, 0)


def shift_match(rows, cols):
    y0, y1 = max(0, rows[0]), min(h, rows[1])
    x0, x1 = max(31, cols[0]), min(eye_w - 31, cols[1])
    if y1 - y0 < 4 or x1 - x0 < 40:
        return None
    a = left[y0:y1, x0:x1]
    errs = {}
    for d in range(-30, 31):
        b = right[y0:y1, x0 - d:x1 - d]
        errs[d] = float(np.abs(a - b).mean())
    best = min(errs, key=errs.get)
    return {'separation': best, 'residual': round(errs[best], 3), 'residual_at_0': round(errs[0], 3), 'rows': [y0, y1], 'cols': [x0, x1]}


out = {'case': os.path.basename(case.rstrip('/')), 'capture': os.path.basename(capture), 'size': [w, h], 'eye_width': eye_w,
       'stereo': stereo, 'meta': meta, 'elements': {}}
if not stereo:
    print(json.dumps(out))
    sys.exit(0)
for name, rgb in COLOURS.items():
    title = 'rig-' + name if name.startswith(('inactive', 'active')) else None
    rows = [0, h]
    if title:
        for win in windows:
            if win.get('caption') == title:
                x, y, ww, hh = device(win['fg'])
                rows = [y + 40, min(h, y + hh)]
    l, ln = first_column(left, rgb, rows)
    r, rn = first_column(right, rgb, rows)
    if l is not None and r is not None:
        out['elements'][name] = {'separation': l - r, 'left_first': l, 'right_first': r, 'pixels': [ln, rn]}
# Plasma's elements, by their frames
for win in windows:
    if win.get('deleted') or win.get('hidden'):
        continue
    x, y, ww, hh = device(win['fg'])
    if win.get('desk'):
        # a strip of the wallpaper under nothing but itself: the top 1 to 7 % of the output, away from the sides' cut
        out['elements']['wallpaper'] = shift_match([int(0.01 * h), int(0.07 * h)], [int(0.15 * eye_w), int(0.85 * eye_w)])
    elif win.get('dock'):
        out['elements']['panel'] = shift_match([y + 6, y + hh - 6], [x + 60, x + ww - 60])
    elif win.get('notif'):
        out['elements']['notification'] = shift_match([y + 8, y + hh - 8], [x + 8, x + ww - 8])
    elif win.get('osd'):
        out['elements']['osd'] = shift_match([y + 8, y + hh - 8], [x + 8, x + ww - 8])
    elif 'kscreenlocker' in (win.get('rn') or '') or 'kscreenlocker' in (win.get('cls') or ''):
        out['elements']['lock-screen-middle'] = shift_match([int(0.35 * h), int(0.65 * h)], [int(0.35 * eye_w), int(0.65 * eye_w)])
        out['elements']['lock-screen-corner'] = shift_match([int(0.02 * h), int(0.12 * h)], [int(0.05 * eye_w), int(0.25 * eye_w)])
# elements drawn inside one full-output surface, by their place on a 1920 by 1080 output (read from the published build's captures)
REGIONS = {
    'splash': {'splash-background': ((0.65, 0.85), (0.10, 0.30)), 'splash-box': ((0.37, 0.45), (0.40, 0.46)),
               'splash-swirl': ((0.42, 0.53), (0.47, 0.53))},
    'lock': {'lock-clock': ((0.07, 0.17), (0.40, 0.60)), 'lock-wallpaper': ((0.55, 0.75), (0.05, 0.30))},
}
for name, ((r0, r1), (c0, c1)) in REGIONS.get(meta.get('case'), {}).items():
    out['elements'][name] = shift_match([int(r0 * h), int(r1 * h)], [int(c0 * eye_w), int(c1 * eye_w)])
if meta.get('case') == 'splash':
    # the box is translucent over the background's texture: its place is its left edge, the column where the brightness
    # changes most along its rows, in each eye
    out['elements'].pop('splash-box', None)
    y0, y1, x0, x1 = int(0.40 * h), int(0.55 * h), int(0.36 * eye_w), int(0.43 * eye_w)
    edges = {}
    for side, eye in (('left', left), ('right', right)):
        grey = eye[y0:y1, x0:x1].mean(axis=2)
        edges[side] = x0 + int(np.argmax(np.abs(np.diff(grey, axis=1)).sum(axis=0)))
    out['elements']['splash-box-edge'] = {'separation': edges['left'] - edges['right'], 'left_x': edges['left'], 'right_x': edges['right']}
if meta.get('case') == 'lock':
    # the panel and the desktop lie under the lock screen: their frames say nothing of what is shown
    out['elements'].pop('panel', None)
    out['elements'].pop('wallpaper', None)
# a player's own subtitle: its white glyphs in the lower part of the player's window, in each eye, and the shift that lays
# the right eye's glyphs over the left eye's best; the video's colour in each eye says whether the film is shown in 3D
for win in windows:
    if win.get('caption') != 'rig-player':
        continue
    x, y, ww, hh = device(win['cg'])
    y0, y1 = y + int(0.55 * hh), y + hh
    x0, x1 = max(31, x), min(eye_w - 31, x + ww)
    lm = (left[y0:y1, x0:x1] >= 230).all(axis=2)
    best, overlap = None, -1
    for d in range(-30, 31):
        rm = (right[y0:y1, x0 - d:x1 - d] >= 230).all(axis=2)
        o = int((lm & rm).sum())
        if o > overlap:
            best, overlap = d, o
    rm0 = (right[y0:y1, x0:x1] >= 230).all(axis=2)
    out['elements']['player-subtitle'] = {'separation': best, 'glyph_pixels': [int(lm.sum()), int(rm0.sum())],
                                          'differing_at_0': int((lm ^ rm0).sum()), 'rows': [y0, y1], 'cols': [x0, x1]}
    cy, cx = y + hh // 3, x + ww // 2
    out['elements']['player-video-colour'] = {'left_rgb': [int(v) for v in left[cy, cx]], 'right_rgb': [int(v) for v in right[cy, cx]]}
print(json.dumps(out))
