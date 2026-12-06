#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""rig-eye-shift.py ROW...: the horizontal shift between the two eyes of each kept picture (taken-*.ppm), the panel's halves
compared over the rows that carry the content, shifts -24..24 panel pixels; the shift with the least mean difference and
that difference. Row 1034, continuation 8 (one separation at two transmission sizes, measured)."""
import json, pathlib, sys
import numpy as np
for name in sys.argv[1:]:
    row = pathlib.Path(name); res = []
    for p in sorted(row.glob('taken-*.ppm'), key=lambda q: int(q.name.split('-')[1])):
        d = p.read_bytes(); parts = d.split(b'\n', 3); w, h = map(int, parts[1].split())
        a = np.frombuffer(parts[3], np.uint8).reshape(h, w, 3).astype(float).mean(axis=2)
        left, right = a[:, :w // 2], a[:, w // 2:]
        rows = np.where(left.std(axis=1) > 2)[0]          # rows with content in the left eye
        band = slice(rows.min(), rows.max() + 1) if len(rows) else slice(0, h)
        best = None
        for s in range(-24, 25):
            l = left[band, max(0, s):w // 2 + min(0, s)]; r = right[band, max(0, -s):w // 2 - max(0, s)]
            e = float(np.abs(l - r).mean())
            if best is None or e < best[1]: best = (s, e)
        res.append({'picture': p.name, 'shiftPanelPx': best[0], 'meanDifference': round(best[1], 3)})
    print(json.dumps({'row': row.name, 'pictures': res}))
