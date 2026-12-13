#!/usr/bin/env python3
"""summary.py OUT_DIR: the table of the half-size-views rows from their outputs (OUT_DIR/base and OUT_DIR/new): for every capture
shape.py measured, what it shows on each generation (one picture or a pair, the eye in each half), each eye's shown
rectangle as width over height and its disc's width over height; for the rows that must not change (marked files, a pair by
its shape, a flat picture) the number of pixels that differ between the two generations' captures, whole and inside the
picture. Markdown on standard output."""
import json, os, sys
import numpy as np
from PIL import Image

out = sys.argv[1]
same_rows = ('r09-marked-pns', 'r10-marked-pns-chosen', 'r11-jps-halfflag', 'r12-jps-noflag', 'r13-square-by-shape', 'r14-flat')


def shapes(tag):
    result = {}
    folder = os.path.join(out, tag)
    if not os.path.isdir(folder):
        return result
    for name in sorted(os.listdir(folder)):
        if name.endswith('.shape.jsonl'):
            for line in open(os.path.join(folder, name)):
                d = json.loads(line)
                result[d['capture']] = d
    return result


def cell(d):
    if not d:
        return 'not run'
    eyes = '; '.join('%s %s, disc %s' % (e.get('label'), e.get('rect_aspect'), e.get('disc_aspect')) for e in d['eyes'])
    return '%s (%dx%d): %s' % (d['shows'], d['size'][0], d['size'][1], eyes)


base, new = shapes('base'), shapes('new')
print('| Capture | Base | New |')
print('|---|---|---|')
for capture in sorted(set(base) | set(new)):
    print('| %s | %s | %s |' % (capture.replace('.png', ''), cell(base.get(capture)), cell(new.get(capture))))
print()
print('| Unchanged row | Capture | Pixels differing, whole capture | Inside the picture |')
print('|---|---|---|---|')
for row in same_rows:
    for tagname in ('1-shown', '2-later'):
        a = os.path.join(out, 'base', '%s.%s.png' % (row, tagname))
        b = os.path.join(out, 'new', '%s.%s.png' % (row, tagname))
        if not (os.path.exists(a) and os.path.exists(b)):
            print('| %s | %s | missing | |' % (row, tagname))
            continue
        x = np.array(Image.open(a).convert('RGB')).astype(int)
        y = np.array(Image.open(b).convert('RGB')).astype(int)
        if x.shape != y.shape:
            print('| %s | %s | sizes differ %s %s | |' % (row, tagname, x.shape, y.shape))
            continue
        diff = (np.abs(x - y).sum(axis=2) > 0)
        d = new.get('%s.%s.png' % (row, tagname)) or {}
        inside = 0
        h, w = diff.shape
        halves = 2 if w >= 2 * h * 1.2 else 1
        for i, e in enumerate(d.get('eyes', [])):
            if 'rect' in e:
                x0, y0, rw, rh = e['rect']
                ox = i * (w // halves)
                inside += int(diff[y0:y0 + rh, ox + x0:ox + x0 + rw].sum())
        print('| %s | %s | %d | %d |' % (row, tagname, int(diff.sum()), inside))
