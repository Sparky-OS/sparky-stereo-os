#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""zm_levels.py CASE_DIR: the separation between the eyes of each element in every capture of one case of the zoom rig, as JSON.

A capture is ScreenShot2's picture of an output, both eyes side by side (left eye first) on a 3D output, in device pixels. The
separation of an element is its place in the left eye minus its place in the right eye: positive in front of the screen.

Where an element is: its frame from KWin's windows (windows-scene.json, logical pixels), taken through the effect as the capture
had it (captures.jsonl: the zoom and the pointer).
- Zoom (proportional tracking, the default): a logical point x shows at -int(P * (z - 1)) + z * x, P the pointer, per axis.
- The Magnifier: the glass (200 by 200 logical, the default) is centred on the pointer; inside it a point x of the source shows
  at P + z * (x - P), so the edge of the window under the pointer shows at the glass's centre. Its frame is five black pixels
  around the glass.
How far apart: a region around one edge of the element (a flat-colour window's side, the edge between the window under the glass
and the wallpaper) or inside a textured element (the wallpaper, the panel, a notification): the shift d, from -48 to 48 device
pixels, for which the left eye's region equals the right eye's region moved by d best (mean absolute difference); the residual at
d and at 0 are kept beside it. The frame: the first column of black in its rows, in each eye.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

case = sys.argv[1]
meta = json.load(open(os.path.join(case, 'meta.json')))
scale = float(meta.get('scale', 1))
LW, LH = round(1920 / scale), round(1080 / scale)
RANGE = 48
GLASS = 100  # half the glass, logical
try:
    windows = json.load(open(os.path.join(case, 'windows-scene.json')))['windows'] or []
except (OSError, ValueError, KeyError):
    windows = []
captures = []
try:
    with open(os.path.join(case, 'captures.jsonl')) as f:
        captures = [json.loads(line) for line in f if line.strip()]
except OSError:
    pass


def window(pred):
    for w in windows:
        if not w.get('deleted') and not w.get('hidden') and pred(w):
            return w
    return None


def frame(w):
    return w['fg'] if w else None


def zoom_map(x, p, z, out0):
    # logical x on the whole desktop to logical x on the output that starts at out0
    t = -int(p * (z - 1)) if z != 1 else 0
    return t + z * x - out0


def glass_map(x, p, z):
    return p + z * (x - p)


def shift_match(left, right, rows, cols):
    h, eye_w = left.shape[0], left.shape[1]
    y0, y1 = max(0, int(rows[0])), min(h, int(rows[1]))
    x0, x1 = max(RANGE + 1, int(cols[0])), min(eye_w - RANGE - 1, int(cols[1]))
    if y1 - y0 < 4 or x1 - x0 < 16:
        return None
    a = left[y0:y1, x0:x1]
    errs = {}
    for d in range(-RANGE, RANGE + 1):
        b = right[y0:y1, x0 - d:x1 - d]
        errs[d] = float(np.abs(a - b).mean())
    best = min(errs, key=errs.get)
    return {'separation': best, 'residual': round(errs[best], 3), 'residual_at_0': round(errs[0], 3),
            'rows': [y0, y1], 'cols': [x0, x1]}


def first_black(eye, rows, cols):
    y0, y1 = max(0, int(rows[0])), min(eye.shape[0], int(rows[1]))
    x0, x1 = max(0, int(cols[0])), min(eye.shape[1], int(cols[1]))
    mask = (eye[y0:y1, x0:x1] <= 20).all(axis=2)
    found = np.where(mask.sum(axis=0) >= 8)[0]
    return int(x0 + found[0]) if len(found) else None


def device(v):
    return v * scale


out = {'case': os.path.basename(case.rstrip('/')), 'meta': meta, 'captures': []}
blue = frame(window(lambda w: w.get('caption') == 'rig-inactive-1'))
green = frame(window(lambda w: w.get('caption') == 'rig-active'))
orange = frame(window(lambda w: w.get('caption') == 'rig-inactive-2'))
player = frame(window(lambda w: w.get('caption') == 'rig-player'))
dock = frame(window(lambda w: w.get('dock')))
notif = frame(window(lambda w: w.get('notif')))
desk = window(lambda w: w.get('desk'))
popups = sorted([w for w in windows if (w.get('menu') or w.get('popup')) and w.get('caption') != 'rig-active' and not w.get('notif')
                 and not w.get('dock') and not w.get('desk')], key=lambda w: w['fg'][0])

for c in captures:
    entry = {'tag': c['tag'], 'output': c['output'], 'zoom': c['zoom'], 'pointer': c['pointer'], 'effect': c['effect'], 'elements': {}}
    out['captures'].append(entry)
    path = os.path.join(case, c['file'])
    if not os.path.exists(path):
        entry['error'] = 'no capture'
        continue
    img = np.asarray(Image.open(path).convert('RGB')).astype(int)
    h, w, _ = img.shape
    out0 = int(c['output'].split('-')[1]) * LW
    if w != 2 * 1920:
        entry['stereo'] = False
        continue
    entry['stereo'] = True
    eye_w = w // 2
    left, right = img[:, :eye_w], img[:, eye_w:]
    z = float(c['zoom'])
    px, py = c['pointer']
    el = entry['elements']
    if c['effect'] == 'zoom':
        zx = lambda x: device(zoom_map(x, px, z, out0))
        zy = lambda y: device(zoom_map(y, py, z, 0))

        def in_view(x, rows):
            # an edge is measured only where the zoomed view shows it, with room for the shifts on both sides
            return RANGE + 40 <= x <= eye_w - RANGE - 40 and rows[1] - rows[0] >= 8 and rows[0] < h and rows[1] > 0

        def edge(name, f, side, rows_frac=(0.25, 0.85), rows_abs=None):
            if not f:
                return
            x = f[0] + (f[2] if side == 'right' else 0)
            rows = [zy(rows_abs[0]), zy(rows_abs[1])] if rows_abs else [zy(f[1] + rows_frac[0] * f[3]), zy(f[1] + rows_frac[1] * f[3])]
            rows = [max(0, rows[0]), min(h, rows[1])]
            if not in_view(zx(x), rows):
                return
            cols = [zx(x) - 40 * z * scale, zx(x) + 40 * z * scale]
            m = shift_match(left, right, rows, cols)
            if m:
                el[name] = m

        # each eye's own edges: the enlargement is the same in both eyes (the active window's width), and a pan moves both alike
        def columns(eye, rgb, f):
            if not f:
                return None
            y0, y1 = int(max(0, zy(f[1] + 0.25 * f[3]))), int(min(h, zy(f[1] + 0.85 * f[3])))
            if y1 - y0 < 8:
                return None
            mask = (np.abs(eye[y0:y1] - np.array(rgb)) <= 40).all(axis=2)
            cols = np.where(mask.sum(axis=0) >= 8)[0]
            if not len(cols):
                return None
            return [int(cols[0]), int(cols[-1])]

        for name, rgb, f in (('active-columns', (0, 200, 0), green), ('inactive-1-columns', (0, 0, 255), blue)):
            lc, rc = columns(left, rgb, f), columns(right, rgb, f)
            if lc and rc:
                el[name] = {'left_eye': lc, 'right_eye': rc, 'widths': [lc[1] - lc[0] + 1, rc[1] - rc[0] + 1]}
        edge('inactive-1', blue, 'right')
        edge('active', green, 'left')
        edge('inactive-2', orange, 'right')
        if blue and green and in_view(zx(blue[0] + blue[2]) + 30 * scale, [0, h]) and in_view(zx(green[0]) - 30 * scale, [0, h]):
            # the wallpaper between the window beneath and the active one, away from both
            m = shift_match(left, right, [zy(blue[1] + 0.1 * blue[3]), zy(blue[1] + 0.9 * blue[3])],
                            [zx(blue[0] + blue[2]) + 30 * scale, zx(green[0]) - 30 * scale])
            if m:
                el['wallpaper'] = m
        if dock and z == 1:
            # at 1x only: under the zoom the panel's translucent middle lets a region match the wallpaper behind it; its left part, where its own icons are: its middle is translucent over the wallpaper
            m = shift_match(left, right, [zy(dock[1] + 6), zy(dock[1] + dock[3] - 6)], [zx(dock[0] + 8), zx(dock[0] + 0.16 * LW)])
            if m:
                el['panel'] = m
        if notif:
            m = shift_match(left, right, [zy(notif[1] + 8), zy(notif[1] + notif[3] - 8)], [zx(notif[0] - 20), zx(notif[0] + 0.6 * notif[2])])
            if m:
                el['notification'] = m
        # the menu at its left side; the sub-menu, which opens over the menu's right part, at its right side
        for name, f, side in zip(('menu', 'sub-menu'), [p['fg'] for p in popups], ('left', 'right')):
            edge(name, f, side, (0.2, 0.8))
        if player:
            # a declared film shows another picture in each eye (here red and blue): the player's place is its title bar's
            # left side, the decoration being the same picture in both eyes
            edge('player-frame', player, 'left', rows_abs=(player[1] + 4, player[1] + 24))
            cx, cy = int(zx(player[0] + 0.5 * player[2])), int(zy(player[1] + 0.5 * player[3]))
            if 0 <= cx < eye_w and 0 <= cy < h:
                el['player-video-colour'] = {'left_rgb': [int(v) for v in left[cy, cx]], 'right_rgb': [int(v) for v in right[cy, cx]]}
    else:
        # the glass, centred on the pointer
        rows = [device(py - 60), device(py + 60)]
        lb = first_black(left, rows, [device(px - GLASS - 60), device(px - GLASS + 40)])
        rb = first_black(right, rows, [device(px - GLASS - 60), device(px - GLASS + 40)])
        if lb is not None and rb is not None:
            el['glass-frame'] = {'separation': lb - rb, 'left_first': lb, 'right_first': rb}
        # inside: the edge of the window under the pointer against the wallpaper (the wallpaper beside it lies in that window's
        # shadow, whose gradient is no level to measure)
        m = shift_match(left, right, [device(py - 60), device(py + 60)], [device(px - 70), device(px + 30)])
        if m:
            el['glass-window-edge'] = m
        # outside the glass, as without the effect: the window beneath's left side and the active window's left side
        if green:
            m = shift_match(left, right, [device(green[1] + 0.25 * green[3]), device(green[1] + 0.85 * green[3])],
                            [device(green[0] - 40), device(green[0] + 40)])
            if m:
                el['active'] = m
        if blue:
            m = shift_match(left, right, [device(blue[1] + 0.25 * blue[3]), device(blue[1] + 0.85 * blue[3])],
                            [device(blue[0] - 40), device(blue[0] + 40)])
            if m:
                el['inactive-1-left'] = m
print(json.dumps(out))
