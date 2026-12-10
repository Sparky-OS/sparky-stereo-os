#!/usr/bin/env python3
"""analyse-step4.py ROWS OXYGEN: the account rows of rows-step4.sh read again on the host. Per login row: the type and
settings Plasma reports, the move's mark, the problems kept, and the screen: for a new account the capture measured by
eye-compare.py against the default picture (OXYGEN: a folder with images/1920x1080.png and the pair sparkyos-oxygen-3d.pns);
for an account with its own picture shown "Scaled, keep proportions" on a red background, the mean colour of the
strips left and right of the 1440x1080 picture (red when the fill mode and colour were carried) and of its middle."""
import os, subprocess, sys
from PIL import Image
rows, oxy = sys.argv[1], sys.argv[2]
here = os.path.dirname(os.path.abspath(__file__))
def read(p):
    try: return open(p).read().strip()
    except OSError: return "-"
def mean(im, box):
    c = im.crop(box).resize((1, 1), Image.BOX).getpixel((0, 0)); return tuple(c[:3])
for name in sorted(os.listdir(rows)):
    d = os.path.join(rows, name)
    if not os.path.isdir(d) or name.startswith("prep-"): continue
    print("==", name, "exit", read(os.path.join(d, "exit.txt")))
    print("  type:", read(os.path.join(d, "type-at-login.txt")))
    print("  settings:", read(os.path.join(d, "settings-at-login.txt")))
    st = read(os.path.join(d, "state.txt")); print("  mark:", "wallpaper-type-v1" in st)
    pr = read(os.path.join(d, "problems.txt")).splitlines(); print("  problems:", " | ".join(pr[-3:]))
    cap = os.path.join(d, "capture-login.png")
    if not os.path.exists(cap): print("  no capture"); continue
    im = Image.open(cap).convert("RGB"); w, h = im.size; eyes = 2 if w == 3840 else 1; ew = w // eyes
    if name.endswith(("-new", "-new-3d")):
        for f in ("images/1920x1080.png", "sparkyos-oxygen-3d.pns"):
            r = subprocess.run([sys.executable, os.path.join(here, "eye-compare.py"), cap, str(ew), os.path.join(oxy, f)], capture_output=True, text=True)
            print("  against %s: %s" % (f, (r.stdout.strip().splitlines() or [r.stderr.strip()])[-1][:260]))
    else:
        for e in range(eyes):
            x0 = e * ew
            print("  eye %d: left strip %s, middle %s, right strip %s" % (e, mean(im, (x0 + 20, 100, x0 + 220, h - 100)),
                  mean(im, (x0 + 760, 300, x0 + 1160, 700)), mean(im, (x0 + ew - 220, 100, x0 + ew - 20, h - 100))))
    n = read(os.path.join(d, "notifications.txt"))
    if "Notify" in n:
        print("  notices:", " ".join(l.strip() for l in n.splitlines() if l.strip().startswith("string"))[:600])
