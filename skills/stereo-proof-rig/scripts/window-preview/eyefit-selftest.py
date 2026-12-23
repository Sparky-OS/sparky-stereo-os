#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""eyefit-selftest.py ROW [TAG]: proves on a green row that eyefit.py can fail (row 1309, the second reading of continuation 4).
ROW is a row that eyefit.py passes (a see-through 3D window's preview on a 3D output; TAG defaults to hover-s0-e1).
Three runs: the row as it is must give VERDICT PASS; a copy whose capture is plain grey must give VERDICT FAIL (the window's
picture is not there); a copy whose right half is the left half must give VERDICT FAIL (the other eye's picture).
Environment (SCALE, OPAQUE, BOUND) is passed through. Ends 0 only when all three are as expected."""
import os, shutil, subprocess, sys, tempfile
from PIL import Image

row, tag = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "hover-s0-e1")
here = os.path.dirname(os.path.abspath(__file__))


def run(folder):
    out = subprocess.run([sys.executable, "-I", os.path.join(here, "eyefit.py"), folder, tag], capture_output=True, text=True)
    last = (out.stdout.strip().splitlines() or ["no output"])[-1]
    return out.returncode, last


def copy(change):
    d = tempfile.mkdtemp(prefix="eyefit-selftest-")
    for name in ("plasmashell.log", tag + "-windows.json"):
        shutil.copy(os.path.join(row, name), d)
    im = Image.open(os.path.join(row, tag + ".png")).convert("RGB")
    change(im).save(os.path.join(d, tag + ".png"))
    return d


def grey(im):
    return Image.new("RGB", im.size, (128, 128, 128))


def left_twice(im):
    w, h = im.size
    out = im.copy()
    out.paste(im.crop((0, 0, w // 2, h)), (w // 2, 0))
    return out


bad = 0
for what, folder, want in (("the row as it is", row, 0), ("a grey capture", copy(grey), 1), ("the left half in both eyes", copy(left_twice), 1)):
    code, last = run(folder)
    good = (code == 0) == (want == 0) and ("VERDICT PASS" in last) == (want == 0)
    bad += not good
    print("%s: exit %d, %s -> %s" % (what, code, last, "as expected" if good else "NOT AS EXPECTED"))
    if folder != row:
        shutil.rmtree(folder)
print("SELFTEST", "PASS" if not bad else "FAIL")
sys.exit(1 if bad else 0)
