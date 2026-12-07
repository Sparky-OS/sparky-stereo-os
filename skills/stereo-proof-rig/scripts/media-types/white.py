#!/usr/bin/python3 -I
# white.py LABEL=CAPTURE ...: the white pixels (each channel at least 220) of each capture; a side by side 3D
# capture (twice as wide as 16:9) is counted per eye, left eye first. Text on a player's picture is the difference.
import sys
from PIL import Image
for arg in sys.argv[1:]:
    label, path = arg.split("=", 1)
    im = Image.open(path).convert("RGB")
    w, h = im.size
    halves = [(0, w // 2), (w // 2, w)] if w * 9 >= h * 32 else [(0, w)]
    counts = []
    for x0, x1 in halves:
        band = im.crop((x0, 0, x1, h))
        counts.append(sum(1 for r, g, b in band.getdata() if r >= 220 and g >= 220 and b >= 220))
    print(f"{label}\t{w}x{h}\t" + "\t".join(map(str, counts)))
