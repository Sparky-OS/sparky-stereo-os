#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# onset.py WAV...: for each recording, the second the sound starts and ends (the first and last 10 ms window whose peak in
# any channel is above -60 dBFS), the length of the recording, and every silence of 50 ms or more between start and end.
# Uses chan.py's reader (beside this file or in /samples/tools). Row 642, continuation 17.
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402
from chan import read_wav  # noqa: E402

for path in sys.argv[1:]:
    x, rate = read_wav(path)
    w = rate // 100
    n = x.shape[0] // w
    peaks = np.abs(x[: n * w]).reshape(n, w, x.shape[1]).max(axis=(1, 2))
    on = np.nonzero(peaks > 10 ** (-60 / 20))[0]
    if on.size == 0:
        print(json.dumps({"file": os.path.basename(path), "length_s": round(x.shape[0] / rate, 2), "sound": None}))
        continue
    gaps, prev = [], on[0]
    for i in on[1:]:
        if i - prev > 5:
            gaps.append([round((prev + 1) / 100, 2), round(i / 100, 2)])
        prev = i
    print(json.dumps({"file": os.path.basename(path), "length_s": round(x.shape[0] / rate, 2), "start_s": round(on[0] / 100, 2),
                      "end_s": round((on[-1] + 1) / 100, 2), "sounding_s": round((on[-1] + 1 - on[0]) / 100, 2), "gaps": gaps}))
