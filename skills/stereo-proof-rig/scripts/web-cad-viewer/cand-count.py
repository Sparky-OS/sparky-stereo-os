#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# cand-count.py ROWDIR: a signal measurement row (steps/still-signals*.txt): for each "log CAND NAME" window, the presents of
# two eyes the host logged in it, with their times after the window's start (the step log's seconds). Row 1207.
import datetime, re, sys, os
d = sys.argv[1]
marks = []
for l in open(os.path.join(d, "steps.log")):
    m = re.match(r"(\S+)Z LOG CAND (\S+)", l)
    if m:
        marks.append((datetime.datetime.fromisoformat(m.group(1)), m.group(2)))
pres = []
for l in open(os.path.join(d, "browser-webglstereo.txt")):
    m = re.match(r"(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d\.\d+) UTC .*present two eyes", l)
    if m:
        pres.append(datetime.datetime.fromisoformat(m.group(1)))
for i, (t, n) in enumerate(marks[:-1]):
    t2 = marks[i + 1][0]
    c = [p for p in pres if t <= p < t2]
    print("%-22s %s to %s: %d presents %s" % (n, t.time(), t2.time(), len(c),
                                              " ".join("+%.2f" % (p - t).total_seconds() for p in c[:8])))
