#!/usr/bin/python3
"""analyse-c6.py OUT PICTURES: each row of rows-c6.sh measured against its own picture (analyse-flat.py's measure: per
eye, whole picture or left or right half), with the desktop's settings and the marks the row wrote."""
import os
import sys

sys.argv, here = [sys.argv[0], sys.argv[1], sys.argv[2]], os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, "analyse-flat.py")).read().split("\nfor case in sorted")[0]
ns = {"__file__": os.path.join(here, "analyse-flat.py")}
exec(compile(src, "analyse-flat.py", "exec"), ns)
out, pics = sys.argv[1], sys.argv[2]
reference = {"moved-pair": "stereo-pair-3840x1080.pns", "untick-pair": "stereo-pair-3840x1080.pns",
             "earlier": "flat-ultrawide-3440x1440.jpg", "tick": "flat-ultrawide-3440x1440.jpg"}
for case in sorted(os.listdir(out)):
    path = os.path.join(out, case)
    kind = next((k for k in reference if ("-" + k + "-") in case), None)
    if not kind or not os.path.isdir(path):
        continue
    print("==", case)
    for line in open(os.path.join(path, "marks.txt"), errors="replace"):
        line = line.split(" ", 1)[-1].strip()
        if not line.startswith(("login", "plasma up", "scenario done", "captured")):
            print("  ", line[:220])
    for cap in ("capture-before.png", "capture.png"):
        if os.path.exists(os.path.join(path, cap)):
            for line in ns["measure"](os.path.join(path, cap), os.path.join(pics, reference[kind])):
                print("  ", cap, line)
