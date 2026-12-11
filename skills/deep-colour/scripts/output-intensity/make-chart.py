"""Make the row 687 chart: a 16-bit XBGR16161616 picture (wl_shm 'XB48') for the colour-chart client, and its map.

    python3 -I make-chart.py OUTDIR [WIDTH HEIGHT]

The picture is in KWin's sRGB (BT.709 primaries, D65, gamma 2.2: ColorDescription::sRGB), as an ordinary client is.
Left half, top to bottom:
  - the ColorChecker Classic, 6 x 4 patches (X-Rite 2016 CIELAB D50, adapted to D65 with Bradford), each 160 x 90;
  - a grey wedge of 11 steps (encoded 0, 0.1, ... 1.0);
  - a hue ring: 12 patches at Oklab L 0.65, C 0.10, hue 0, 30, ... 330 degrees (all inside BT.709);
  - a saturated row: the BT.709 primaries and secondaries at full and half drive.
Right half: ramps of 960 16-bit values, one per column, each 120 lines tall:
  - grey 0x8000 + i; red-ish (R 0x8000 + i, G 0x4000, B 0x2000); a ramp across hue (R 0xC000, G 0x6000 + i * 16,
    B 0x3000), so a ramp keeps 1 level per column at 16 bits, about 4 at 8 bits... and the narrow ones 1/68 of the range.
The map (chart.json) gives each patch's rectangle, its 16-bit values and its linear values.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import colourmodel as cm  # noqa: E402


def enc16(lin):
    return np.clip(np.round(cm.gamma22_encode(np.clip(lin, 0, 1)) * 65535), 0, 65535).astype(np.uint16)


def main():
    out = sys.argv[1]
    w = int(sys.argv[2]) if len(sys.argv) > 2 else 1920
    h = int(sys.argv[3]) if len(sys.argv) > 3 else 1080
    os.makedirs(out, exist_ok=True)
    img = np.zeros((h, w, 4), dtype=np.uint16)
    img[..., 3] = 0xFFFF
    img[..., 0:3] = 0x4000
    patches = []

    def patch(name, kind, x, y, pw, ph, lin=None, value16=None):
        v = enc16(np.asarray(lin)) if value16 is None else np.asarray(value16, dtype=np.uint16)
        img[y:y + ph, x:x + pw, 0:3] = v
        patches.append({"name": name, "kind": kind, "rect": [x, y, pw, ph], "value16": [int(c) for c in v],
                        "linear": [float(c) for c in (cm.gamma22_decode(v / 65535.0))]})

    chart = cm.chart_linear(cm.BT709)
    for i, (name, lin, raw) in enumerate(chart):
        kind = "neutral" if i >= 18 else "chart"
        patch(name, kind, (i % 6) * 160, (i // 6) * 90, 160, 90, lin)
    for i in range(11):
        v = int(round(i / 10 * 65535))
        patch("grey %d%%" % (i * 10), "grey", i * 87, 360, 87, 90, value16=[v, v, v])
    m = cm.to_xyz_matrix(cm.BT709)
    minv = np.linalg.inv(m)
    for i in range(12):
        hue = np.radians(i * 30)
        lab = np.array([0.65, 0.10 * np.cos(hue), 0.10 * np.sin(hue)])
        lin = minv @ cm.oklab_to_xyz(lab)
        assert np.all(lin >= 0) and np.all(lin <= 1), (i, lin)
        patch("hue %d" % (i * 30), "hue", i * 80, 450, 80, 90, lin)
    prim = [("red", [1, 0, 0]), ("green", [0, 1, 0]), ("blue", [0, 0, 1]), ("cyan", [0, 1, 1]), ("magenta", [1, 0, 1]),
            ("yellow", [1, 1, 0])]
    for i, (name, lin) in enumerate(prim):
        patch(name + " full", "primary", i * 80, 540, 80, 90, np.array(lin, dtype=float))
        patch(name + " half", "primary", 480 + i * 80, 540, 80, 90, np.array(lin, dtype=float) * 0.2176)
    ramps = [("grey ramp", lambda i: (0x8000 + i, 0x8000 + i, 0x8000 + i)),
             ("red ramp", lambda i: (0x8000 + i, 0x4000, 0x2000)),
             ("green ramp", lambda i: (0xC000, 0x6000 + i, 0x3000))]
    for r, (name, f) in enumerate(ramps):
        y = r * 120
        for i in range(960):
            img[y:y + 120, 960 + i, 0:3] = f(i)
        patches.append({"name": name, "kind": "ramp", "rect": [960, y, 960, 120], "values16": [list(f(i)) for i in (0, 959)]})
    img.astype("<u2").tofile(os.path.join(out, "chart-%dx%d.xb48" % (w, h)))
    with open(os.path.join(out, "chart.json"), "w") as fh:
        json.dump({"size": [w, h], "format": "XB48 (DRM_FORMAT_XBGR16161616, little endian, R first)",
                   "space": "KWin sRGB: BT.709, D65, gamma 2.2", "patches": patches}, fh, indent=1)
    print("chart %dx%d, %d patches" % (w, h, len(patches)))


if __name__ == "__main__":
    main()
