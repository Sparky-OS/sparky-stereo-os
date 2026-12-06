#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""rig-phase-rates.py ROW: pictures the receiver took a second before, during and after the mode change (at.log's to-plain and
back-to-split uptimes), from receiver-frames.log (taken L R ns-since-boot), with distinct left numbers and pictures whose two
eyes read one number. Row 1034, continuation 8."""
import json, pathlib, sys
row = pathlib.Path(sys.argv[1])
steps = {}
for line in (row / 'at.log').read_text().splitlines():
    name = line.split()[0]
    up = float(line.rsplit('uptime=', 1)[1])
    steps[name] = up
t0, t1 = steps['to-plain'], steps['back-to-split']
frames = []
for line in (row / 'receiver-frames.log').read_text().splitlines():
    p = line.split()
    if len(p) >= 4:
        frames.append((int(p[1]), int(p[2]), int(p[3]) / 1e9))
first, last = frames[0][2], frames[-1][2]
phases = {'before': (first, t0), 'during': (t0, t1), 'after': (t1, last)}
out = {}
for name, (a, b) in phases.items():
    sel = [f for f in frames if a <= f[2] < b]
    span = max(b - a, 1e-9)
    out[name] = {'seconds': round(span, 2), 'taken': len(sel), 'takenPerSecond': round(len(sel) / span, 1),
                 'distinctLeft': len({f[0] for f in sel}), 'distinctPerSecond': round(len({f[0] for f in sel}) / span, 1),
                 'bothEyesOneNumber': sum(1 for f in sel if f[0] == f[1] and f[0] > 0), 'unread': sum(1 for f in sel if f[0] <= 0 or f[1] <= 0)}
print(json.dumps(out))
