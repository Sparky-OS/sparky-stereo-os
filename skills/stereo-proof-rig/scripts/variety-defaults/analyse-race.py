#!/usr/bin/python3
"""analyse-race.py OUT: for each row of rows-revert.sh, the pictures plasmashell was asked to show in order (every
evaluateScript or setWallpaper that names a file, with its time and sender; the row's own one-line polls left out), and
the picture the desktop names at the end: "kept" when it is the pair Variety was asked to set (on Plasma's Image, the
left view Variety writes of it), "went back" otherwise, "no verdict" when the ask never came back."""
import os
import re
import sys

out = sys.argv[1]
for case in sorted(os.listdir(out)):
    d = os.path.join(out, case)
    if not os.path.isfile(os.path.join(d, "dbus.txt")):
        continue
    text = open(os.path.join(d, "dbus.txt"), errors="replace").read()
    writes = []
    for b in re.split(r"\n(?=method call|signal|method return|error)", text):
        head = b.splitlines()[0] if b else ""
        if "member=evaluateScript" not in head and "member=setWallpaper" not in head:
            continue
        body = " ".join(b.splitlines()[1:])
        if "print(d.id" in body:
            continue
        pics = sorted(set(re.findall(r"file://[^\"' )\\]+", body)))
        if not pics:
            continue
        t = float(re.search(r"time=([\d.]+)", head).group(1))
        who = re.search(r"sender=(\S+)", head).group(1)
        kind = "setWallpaper" if "setWallpaper" in head else "script"
        writes.append((t, who, kind, ",".join(os.path.basename(p) for p in pics)))
    marks = open(os.path.join(d, "marks.txt"), errors="replace").read().splitlines()
    asked = next((float(m.split()[0]) for m in marks if "Variety asked to set the pair" in m), None)
    last = [m for m in marks if " t+" in m]
    end = last[-1].split(":")[-1] if last else "?"
    # a row whose ask never came back (no reading after it) has no verdict
    # on Plasma's Image Variety shows a pair as its left view, a file of its own (wallpaper-left-view-*.png)
    verdict = "no verdict" if not last else ("kept" if "stereo-pair" in end or "wallpaper-left-view" in end else "went back")
    print("== %s: %s (end %s)" % (case, verdict, os.path.basename(end.strip())))
    for t, who, kind, pics in writes:
        rel = " (%+.2f s from the ask)" % (t - asked) if asked else ""
        print("   %.3f%s %s %s %s" % (t, rel, who, kind, pics))
