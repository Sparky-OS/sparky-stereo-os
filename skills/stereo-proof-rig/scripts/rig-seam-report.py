#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""rig-seam-report.py ROW: the columns beside the seam of each eye in the kept pictures (taken-T-frame-L-R.ppm) of a row whose
content is seam-edges.png (left band red, the split window's right band green, the plain window's right band blue), against
that eye's own source: the left eye's inner edge is its window's right band, the right eye's its window's left band (red).
A picture is in the split mode (a 960-wide window, 1:1) or the plain mode (a 1920-wide window fitted at 0.5 by KWin into
960x540 at y 270) by its frame number against the mode change (at.log, picture-frames.log). Row 1034, continuation 8."""
import json, pathlib, re, sys
import numpy as np
row = pathlib.Path(sys.argv[1])
RED, GREEN, BLUE = (255, 0, 0), (0, 255, 0), (0, 0, 255)
def ppm(p):
    d = p.read_bytes(); parts = d.split(b'\n', 3); w, h = map(int, parts[1].split())
    return np.frombuffer(parts[3], np.uint8).reshape(h, w, 3).astype(int)
# The painted frame at the mode change: the picture's own log (frame, monotonic ns) against at.log's uptimes.
steps = {l.split()[0]: float(l.rsplit('uptime=', 1)[1]) for l in (row / 'at.log').read_text().splitlines()}
painted = [tuple(map(int, l.split()[:2])) for l in (row / 'picture-frames.log').read_text().splitlines() if len(l.split()) >= 2 and l.split()[0].isdigit()]
def frame_at(t):
    best = None
    for f, ns in painted:
        if ns / 1e9 <= t: best = f
    return best
to_plain, back = frame_at(steps['to-plain']), frame_at(steps['back-to-split'])
out = []
for p in sorted(row.glob('taken-*-frame-*-*.ppm'), key=lambda q: int(q.name.split('-')[1])):
    m = re.match(r'taken-(\d+)-frame-(-?\d+)-(-?\d+)\.ppm', p.name); t, l, r = map(int, m.groups())
    if l < 0 or to_plain is None: continue
    a = ppm(p)
    plain = to_plain + 30 < l < back - 5   # well inside the plain mode (frames in flight at the switch left out)
    split = l < to_plain - 5 or l > back + 30
    if not (plain or split): continue
    rows = slice(300, 780) if plain else slice(300, 1000)  # inside the eye, below the number blocks
    left_inner_src = BLUE if plain else GREEN
    def dev(cols, colour):
        c = a[rows, cols].reshape(-1, 3)
        return float(np.abs(c - np.array(colour)).max()), [round(float(v), 1) for v in c.mean(axis=0)]
    res = {'taken': t, 'frame': l, 'mode': 'plain' if plain else 'split'}
    for name, cols, colour in [('leftInner956to959', slice(956, 960), left_inner_src), ('rightInner960to963', slice(960, 964), RED),
                               ('leftOuter0to3', slice(0, 4), RED), ('rightOuter1916to1919', slice(1916, 1920), left_inner_src)]:
        d, mean = dev(cols, colour); res[name] = {'expected': colour, 'mean': mean, 'maxDeviation': d}
    # The other eye's colour in each inner edge: the share of pixels nearer the other eye's edge colour than their own.
    for name, cols, own, other in [('leftInnerTakesRight', slice(956, 960), left_inner_src, RED), ('rightInnerTakesLeft', slice(960, 964), RED, left_inner_src)]:
        c = a[rows, cols].reshape(-1, 3)
        res[name] = round(float((np.abs(c - np.array(other)).sum(axis=1) < np.abs(c - np.array(own)).sum(axis=1)).mean()), 4)
    out.append(res)
summary = {}
for mode in ('split', 'plain'):
    s = [r for r in out if r['mode'] == mode]
    if s:
        summary[mode] = {'pictures': len(s), 'worstInnerDeviation': max(max(r['leftInner956to959']['maxDeviation'], r['rightInner960to963']['maxDeviation']) for r in s),
                         'worstOuterDeviation': max(max(r['leftOuter0to3']['maxDeviation'], r['rightOuter1916to1919']['maxDeviation']) for r in s),
                         'bleedShare': max(max(r['leftInnerTakesRight'], r['rightInnerTakesLeft']) for r in s)}
print(json.dumps({'row': row.name, 'modeChangeFrames': [to_plain, back], 'summary': summary, 'pictures': out}))
sys.exit(0 if summary.get('plain', {}).get('bleedShare', 1) == 0 and summary.get('split') else 1)
