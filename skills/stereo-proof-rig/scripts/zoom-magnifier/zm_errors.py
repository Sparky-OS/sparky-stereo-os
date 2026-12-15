#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""zm_errors.py RIG_DIR BUILD: how far each element's separation under Zoom is from its separation at 1x in the same row, the
largest per card, scale and zoom, from the levels.json of every one-output Zoom row of BUILD (zoom, zoom-menu, zoom-film), on the
3D output. An element counts where both captures measured it (its residual at the match below a quarter of the residual at 0)."""
import json
import os
import sys
from collections import defaultdict

root, build = sys.argv[1], sys.argv[2]
worst = defaultdict(lambda: (0, None))
for n in sorted(os.listdir(root)):
    parts = n.split('-')
    if parts[0] != build or not (n.split('-', 2)[2].startswith('zoom')):
        continue
    try:
        d = json.load(open(os.path.join(root, n, 'levels.json')))
    except (OSError, ValueError):
        continue
    card, scale = parts[1], d['meta'].get('scale')
    caps = [c for c in d['captures'] if c.get('output') == 'Virtual-0']

    def good(v):
        return isinstance(v, dict) and v.get('separation') is not None and v.get('residual', 1) < 0.25 * max(v.get('residual_at_0', 0), 1e-9)

    base = {}
    for c in caps:
        if c['zoom'] == 1:
            base.update({k: v['separation'] for k, v in c['elements'].items() if good(v)})
    for c in caps:
        if c['zoom'] == 1:
            continue
        for k, v in c['elements'].items():
            if good(v) and k in base:
                err = abs(v['separation'] - base[k])
                key = (card, scale, c['zoom'])
                if err >= worst[key][0]:
                    worst[key] = (err, '%s %s %s: %s at 1x, %s' % (n, c['tag'], k, base[k], v['separation']))
for (card, scale, zoom), (err, where) in sorted(worst.items()):
    print('%-7s scale %-5s zoom %-4s largest error %s px  (%s)' % (card, scale, zoom, err, where))
