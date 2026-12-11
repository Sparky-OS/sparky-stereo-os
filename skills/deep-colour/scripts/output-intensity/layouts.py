"""Row 687 milestone 2: picture and depth, and the iZ3D pair, at two intensities (grabs of one row)."""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from measure import read_ppm

def lv(a):
    return np.round(a * 65535).astype(np.int64)

row = sys.argv[1]
kind = sys.argv[2]
a, b = sys.argv[3], sys.argv[4]
if kind == "pd":
    x, y = lv(read_ppm(f"{row}/chart-{a}.ppm")), lv(read_ppm(f"{row}/chart-{b}.ppm"))
    h = x.shape[0]
    # HDMI 1.4a Figure H-5/H-6 at 1080p: the picture, 45 lines of blanking, the depth (and graphics, its depth, for L + depth + graphics + graphics-depth)
    planes = [("picture", 0, 1080), ("depth", 1125, 2205)] if h == 2205 else [("picture", 0, 1080), ("depth", 1125, 2205), ("graphics", 2250, 3330), ("graphics depth", 3375, 4455)]
    for name, y0, y1 in planes:
        d = np.abs(x[y0:y1] - y[y0:y1])
        print(f"{name}: lines {y0}-{y1}: values {a} and {b} differ in {int((d.max(axis=2) > 0).sum())} pixels, largest {int(d.max())} levels; "
              f"distinct values at {a}: {len(np.unique(x[y0:y1].reshape(-1, 3), axis=0))}")
    for name, y0, y1 in (("blank 1", 1080, 1125),):
        print(f"{name}: max {int(x[y0:y1].max())} at {a}, {int(y[y0:y1].max())} at {b}")
else:
    for panel in ("chart", "front"):
        x, y = lv(read_ppm(f"{row}/{panel}-{a}.ppm")), lv(read_ppm(f"{row}/{panel}-{b}.ppm"))
        d = np.abs(x - y)
        print(f"{'back' if panel == 'chart' else 'front'} panel: values {a} and {b} differ in {int((d.max(axis=2) > 0).sum())} pixels, largest {int(d.max())} levels; "
              f"mean at {a} {x.reshape(-1, 3).mean(axis=0).round(0)}, at {b} {y.reshape(-1, 3).mean(axis=0).round(0)}")
