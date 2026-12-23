#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""ticker.py OUT LIMIT_MS: a process apart from the session that sleeps 10 ms at a time and writes the wall time and the
length of every sleep that came LIMIT_MS or more late (the whole container starved), and the container's cpu.stat
throttling counters every 10 s."""
import sys, time
out = open(sys.argv[1], "a", buffering=1); limit = float(sys.argv[2])
last = time.monotonic(); stat = 0
while True:
    time.sleep(0.01)
    now = time.monotonic(); late = (now - last - 0.01) * 1000; last = now
    if late >= limit:
        out.write("%.3f late %.0f ms\n" % (time.time(), late))
    if now - stat > 10:
        stat = now
        try:
            d = dict(l.split() for l in open("/sys/fs/cgroup/cpu.stat"))
            out.write("%.3f throttled periods %s of %s, %s us\n" % (time.time(), d.get("nr_throttled"), d.get("nr_periods"), d.get("throttled_usec")))
        except OSError as e:
            out.write("no cpu.stat: %s\n" % e)
