#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""compare-passes.py A.jsonl B.jsonl: for each row present in both passes, whether the program's OpenGL Stereo line,
its Variant, its stereo lines, its declarations and what the captures held read the same. Prints one line per row
that differs and a count."""
import json, sys


def key(r):
    caps = r["captures"]
    seen = []
    for c in caps:
        if c["pair"] and c.get("pixelsDifferingEyes") == 0:
            seen.append(("same", c.get("leftKind")))
        elif c["pair"]:
            seen.append(("pair", c.get("leftKind"), c.get("rightKind"), c.get("shiftLeftMinusRight"), c.get("verticalShift"),
                         c.get("pixelsDifferingOutsideFilm")))
        else:
            seen.append(("one", c.get("pictureKind")))
    x11 = r["x11"]["declared"] if isinstance(r["x11"], dict) else r["x11"]
    if isinstance(x11, list):  # window ids differ between runs
        x11 = [sorted(k for k in d) for d in x11]
    lines = sorted(set(l.split("Bino: ", 1)[-1] for l in r["stereoLines"]))
    return (r["stereo"], r["variant"], tuple(lines), r["setContent"], json.dumps(x11), tuple(seen))


a = {json.loads(l)["row"]: json.loads(l) for l in open(sys.argv[1])}
b = {json.loads(l)["row"]: json.loads(l) for l in open(sys.argv[2])}
same = differ = 0
for name in sorted(set(a) & set(b)):
    if key(a[name]) == key(b[name]):
        same += 1
    else:
        differ += 1
        print("DIFFERS", name, "\n  A", key(a[name]), "\n  B", key(b[name]))
print("rows in both: %d, same: %d, differ: %d" % (same + differ, same, differ))
