#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# rig-quiet-clock.py MODE CPU SECONDS OUT: a clock pinned to one processor that never sleeps (spin) or sleeps 10 ms (sleep).
# Every gap over 100 ms is written with its UTC start, its length, the processor time this process was charged across
# the gap, and how many times it was switched out against its will. Reads clocks only; changes nothing.
import os, resource, sys, time
mode, cpu, secs, out = sys.argv[1], int(sys.argv[2]), float(sys.argv[3]), sys.argv[4]
os.sched_setaffinity(0, {cpu})
mono, cput, wall = time.monotonic_ns, time.process_time_ns, time.time_ns
end = mono() + int(secs * 1e9)
n = 0
with open(out, 'a', buffering=1) as f:
    f.write('start\t%s\tcpu %d\t%d\n' % (mode, cpu, wall()))
    last = mono(); lc = cput(); lv = resource.getrusage(resource.RUSAGE_SELF).ru_nivcsw
    while True:
        if mode == 'sleep': time.sleep(0.010)
        now = mono(); c = cput(); n += 1
        d = now - last
        if d > 100_000_000:
            w = wall(); v = resource.getrusage(resource.RUSAGE_SELF).ru_nivcsw
            f.write('gap\t%s\tcpu %d\t%d\t%.1f ms\tcharged %.1f ms\tswitched out %d\n' % (mode, cpu, w - d, d / 1e6, (c - lc) / 1e6, v - lv))
            lv = v
        elif n % 4096 == 0:
            lv = resource.getrusage(resource.RUSAGE_SELF).ru_nivcsw
        last = now; lc = c
        if now > end: break
    f.write('end\t%s\tcpu %d\t%d\treadings %d\n' % (mode, cpu, wall(), n))
