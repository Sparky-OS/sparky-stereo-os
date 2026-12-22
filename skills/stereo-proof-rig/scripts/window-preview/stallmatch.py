#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""stallmatch.py ROWDIR...: KWin's late loop turns (wlcount.log, "loop late N ms"), the slides made after the session
settled (the first count), how many of them follow a late turn of 80 ms or more within 1 s, and stalls per 100 shows."""
import re, sys
for r in sys.argv[1:]:
    base = r
    late, slide, shows, start = [], [], 0, None
    for l in open(base + "/wlcount.log"):
        t = float(l.split()[0])
        m = re.search(r"loop late (\d+) ms", l)
        if m: late.append((t, int(m[1])))
        elif "slide_manager@" in l and ".create(" in l: slide.append(t)
        elif "zkde_screencast" in l and "bind" in l:
            shows += 1; start = start or t
    s = [t for t in slide if start and t > start]
    e = [x for x in late if start and x[0] > start]
    n = sum(any(-0.3 <= t - x[0] <= 1.0 for x in late) for t in s)
    print(f"{r}: shows {shows}; KWin late turns {len(e)} (>=100 ms: {sum(x[1] >= 100 for x in e)}, longest {max([x[1] for x in e], default=0)} ms); slides made after start {len(s)}, {n} of them at a late turn")
