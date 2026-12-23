#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""costtable.py ROWDIR...: sc_cost's samples as one table. A machine under other load does not hold the test window's 60
pictures a second, so beside each percentage stand the pictures the window made and the preview showed, and the processor
time each shown picture took over the idle sample just before it (milliseconds; plasmashell, KWin). The rows named
WHAT-SIDE-N are grouped by WHAT-SIDE, with the range and the median of their samples."""
import os, re, statistics, sys
from costread import attaches
groups = {}
print("row label load(1m) window/s preview/s plasmashell% idle% kwin% idle% ms/picture:plasmashell kwin")
for row in sys.argv[1:]:
    name = os.path.basename(row.rstrip("/")); idle = None
    for l in open(os.path.join(row, "cost.txt")):
        f = l.split(); label, ms, p, k, hz, load = f[0], int(f[1]), int(f[4]), int(f[6]), int(f[8]), f[10]
        a, b = attaches(row, "cost-%s-a" % label), attaches(row, "cost-%s-b" % label)
        r = {s: (b[s] - a.get(s, 0)) * 1000 / ms for s in b}
        win = max((v for s, v in r.items() if s[1] == "wpclient" or not s[1].startswith("plasmashell")), default=0)
        pct = (p * 1e5 / hz / ms, k * 1e5 / hz / ms)
        if label.startswith("idle"):
            idle, base = pct, {s for s, v in r.items() if v > 1}
            continue
        prev = max((v for s, v in r.items() if s[1].startswith("plasmashell") and s not in base), default=0)
        cost = [(pct[i] - idle[i]) * 10 / prev if prev else float("nan") for i in (0, 1)]
        print("%-20s %-6s %5s %5.1f %5.1f   %5.1f %5.1f   %5.1f %5.1f   %5.2f %5.2f" % (name, label, load, win, prev, pct[0], idle[0], pct[1], idle[1], *cost))
        groups.setdefault(re.sub(r"-\d+$", "", name), []).append((float(load), win, prev, pct[0], pct[1], *cost))
for g, v in groups.items():
    c = list(zip(*v))
    print("%-18s n=%d " % (g, len(v)) + "; ".join("%s %.1f to %.1f (median %.1f)" % (t, min(x), max(x), statistics.median(x)) for t, x in
          zip(("load", "window/s", "preview/s", "plasmashell %", "kwin %", "plasmashell ms/picture", "kwin ms/picture"), c)))
