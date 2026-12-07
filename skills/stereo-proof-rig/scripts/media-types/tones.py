#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# tones.py WAV...: what a recording plays over time, for samples whose seconds carry their own tone: every 50 ms window
# whose peak is above -60 dBFS gets its strongest frequency (rounded to 50 Hz), and runs of the same frequency are
# printed as [start_s, end_s, Hz]; silences of 50 ms or more show as gaps between runs. Row 642, continuation 17.
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402
from chan import read_wav  # noqa: E402

for path in sys.argv[1:]:
    x, rate = read_wav(path)
    m = x.mean(axis=1)
    w = rate // 20
    runs = []
    for k in range(m.size // w):
        seg = m[k * w:(k + 1) * w]
        if np.abs(seg).max() <= 10 ** (-60 / 20):
            continue
        spec = np.abs(np.fft.rfft(seg * np.hanning(seg.size)))
        f = int(round(np.fft.rfftfreq(seg.size, 1.0 / rate)[int(np.argmax(spec[1:])) + 1] / 50.0) * 50)
        t0, t1 = k * w / rate, (k + 1) * w / rate
        if runs and runs[-1][2] == f and abs(runs[-1][1] - t0) < 1e-6:
            runs[-1][1] = t1
        else:
            runs.append([t0, t1, f])
    runs = [[round(a, 2), round(b, 2), f] for a, b, f in runs if b - a >= 0.1]
    print(json.dumps({"file": os.path.basename(path), "runs": runs, "heard_s": round(sum(b - a for a, b, _ in runs), 2)}))
