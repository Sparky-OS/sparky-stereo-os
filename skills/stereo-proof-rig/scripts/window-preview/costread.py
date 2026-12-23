#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""costread.py ROWDIR...: settled 6's table from sc_cost: processor load in percent of one processor, the buffers a second
each surface of plasmashell and of the test window was given, and the layer's buffers."""
import os, re, sys
def attaches(row, label):
    out = {}
    try:
        for l in open(os.path.join(row, "wlc", "count-%s.txt" % label)):
            m = re.match(r"pid (\d+) comm (.*) attach wl_surface@(\d+) (\d+)", l)
            if m:
                out[(m[1], m[2], m[3])] = int(m[4])
    except FileNotFoundError:
        pass
    return out
for row in (sys.argv[1:] if __name__ == "__main__" else []):
    print(os.path.basename(row.rstrip("/")), open(os.path.join(row, "run.log")).read().split("\n")[0])
    maps = {l.split()[0]: l.split()[1:] for l in open(os.path.join(row, "smaps.txt"))} if os.path.exists(os.path.join(row, "smaps.txt")) else {}
    for l in open(os.path.join(row, "cost.txt")):
        f = l.split(); label, ms = f[0], int(f[1]); p, k, hz = int(f[4]), int(f[6]), int(f[8])
        a, b = attaches(row, "cost-%s-a" % label), attaches(row, "cost-%s-b" % label)
        rate = sorted(((b[s] - a.get(s, 0)) * 1000 / ms, s[1], s[2]) for s in b if b[s] - a.get(s, 0) > 20)[::-1]
        print("  %-7s plasmashell %5.1f %%  kwin %5.1f %%  load %s  frames/s: %s  %s" % (label, p * 1e5 / hz / ms, k * 1e5 / hz / ms, " ".join(f[10:13]),
              ", ".join("%s@%s %.1f" % (c, i, r) for r, c, i in rate), " ".join(maps.get("cost-" + label, []))))
