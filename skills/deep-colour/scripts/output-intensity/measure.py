"""Measure the guest's 16-bit scanout grabs of the colour chart for row 687.

    CHART_DIR=DIR [SBS_HALF=1] python3 -I measure.py ROWDIR [--edid EDID] [--control ROWDIR] [--anaglyph-from ROWDIR] [--json OUT]

CHART_DIR holds make-chart.py's chart-1920x1080.xb48 and chart.json (default: ./chart beside this script);
SBS_HALF=1 splits a 1920-wide side-by-side (half) grab into its eyes.

Per grab chart-V.ppm (V the colour intensity), against the row's grab at 1.000001 (the shadow pass without the
intensity; at 1 there is no shadow pass on a 2D output) or at 1:
  - greys: chart pixels with R = G = B in the input that changed, and how many of those sit next to a coloured pixel;
  - each colour patch's centre (the patch less 12 pixels at each edge): Oklab lightness and hue change, chroma ratio,
    and the difference from the prediction (the same arithmetic as the shader, in double, on the base grab's values);
  - the ramps' distinct 16-bit levels per channel.
A frame-packing grab (1920x2205) is split into its eyes (lines 0-1079 and 1125-2204); a side-by-side grab (3840 wide
or 1920 wide with half eyes) into halves; the eyes are compared bit for bit. --control compares the grab at 1 with
another row's grab at 1 (the published KWin) bit for bit. --anaglyph-from predicts an anaglyph grab from a 2D row's
grab at the same intensity with KWin's Dubois matrices.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import colourmodel as cm  # noqa: E402

CHART_DIR = os.environ.get("CHART_DIR", os.path.join(os.path.dirname(os.path.abspath(__file__)), "chart"))
CHART = json.load(open(os.path.join(CHART_DIR, "chart.json")))
CHART_IN = np.fromfile(os.path.join(CHART_DIR, "chart-1920x1080.xb48"),
                       dtype="<u2").reshape(1080, 1920, 4)[..., :3].astype(int)
GREY = (CHART_IN[..., 0] == CHART_IN[..., 1]) & (CHART_IN[..., 1] == CHART_IN[..., 2])
ADJ = np.zeros_like(GREY)
for dy in (-1, 0, 1):
    for dx in (-1, 0, 1):
        ADJ |= np.roll(np.roll(~GREY, dy, 0), dx, 1)

def read_ppm(path):
    with open(path, "rb") as f:
        data = f.read()
    parts = data.split(maxsplit=4)
    assert parts[0] == b"P6"
    w, h, maxval = int(parts[1]), int(parts[2]), int(parts[3])
    raw = parts[4]
    if maxval > 255:
        img = np.frombuffer(raw[: w * h * 6], dtype=">u2").reshape(h, w, 3).astype(np.float64) / maxval
    else:
        img = np.frombuffer(raw[: w * h * 3], dtype=np.uint8).reshape(h, w, 3).astype(np.float64) / maxval
    return img


def edid_primaries(path):
    e = open(path, "rb").read()
    lo1, lo2 = e[0x19], e[0x1A]
    hi = e[0x1B:0x23]

    def c(h, l2):
        return ((h << 2) | l2) / 1024.0

    rx, ry = c(hi[0], (lo1 >> 6) & 3), c(hi[1], (lo1 >> 4) & 3)
    gx, gy = c(hi[2], (lo1 >> 2) & 3), c(hi[3], lo1 & 3)
    bx, by = c(hi[4], (lo2 >> 6) & 3), c(hi[5], (lo2 >> 4) & 3)
    wx, wy = c(hi[6], (lo2 >> 2) & 3), c(hi[7], lo2 & 3)
    return {"r": (rx, ry), "g": (gx, gy), "b": (bx, by), "w": (wx, wy)}



DUBOIS_MODERN = (np.array([[0.4154, 0.4710, 0.1669], [-0.0458, -0.0484, -0.0257], [-0.0547, -0.0615, 0.0128]]),
                 np.array([[-0.0109, -0.0364, -0.0060], [0.3756, 0.7333, 0.0111], [-0.0651, -0.1287, 1.2971]]))
DUBOIS_CRT = (np.array([[0.456, 0.500, 0.176], [-0.040, -0.038, -0.016], [-0.015, -0.021, -0.005]]),
              np.array([[-0.043, -0.088, -0.002], [0.378, 0.734, -0.018], [-0.072, -0.113, 1.226]]))


def eyes_of(img):
    h, w = img.shape[:2]
    if h == 2205:
        return img[0:1080], img[1125:2205], "frame packing"
    if w == 3840:
        return img[:, :1920], img[:, 1920:], "side by side full"
    if os.environ.get("SBS_HALF") == "1":
        return img[:, :w // 2], img[:, w // 2:], "side by side half"
    return img, None, "2D"


def patch_centre(img, rect, inset=12):
    x, y, w, h = rect
    return img[y + inset:y + h - inset, x + inset:x + w - inset].reshape(-1, 3).mean(axis=0)


def oklab(encoded, prim):
    m = cm.to_xyz_matrix(prim)
    return cm.xyz_to_oklab(cm.bradford(prim["w"], cm.D65) @ (m @ cm.gamma22_decode(encoded)))


def predict(encoded, prim, v):
    return cm.gamma22_encode(cm.apply_kwin(prim, v, cm.gamma22_decode(encoded)))


def ramp_levels(img, name):
    p = [q for q in CHART["patches"] if q["name"] == name][0]
    x, y, w, h = p["rect"]
    line = np.round(img[y + h // 2, x:x + w] * 65535).astype(int)
    return [len(set(line[:, c].tolist())) for c in range(3)]


def measure_row(rowdir, prim, control=None, anaglyph_from=None):
    grabs = {}
    for name in os.listdir(rowdir):
        if name.startswith("chart-") and name.endswith(".ppm"):
            grabs[name[6:-4]] = read_ppm(os.path.join(rowdir, name))
    out = {"row": os.path.basename(rowdir), "values": {}}
    base_key = "1.000001" if "1.000001" in grabs else "1"
    base_left = eyes_of(grabs[base_key])[0] if base_key in grabs else None
    for key in sorted(grabs, key=float):
        img = grabs[key]
        left, right, layout = eyes_of(img)
        r = {"layout": layout, "grab size": list(img.shape[:2])}
        if right is not None:
            r["eyes bit-identical"] = bool(np.array_equal(left, right))
            r["eyes largest difference (16-bit levels)"] = int(np.round(np.abs(left - right).max() * 65535))
        v = float(key)
        if anaglyph_from is None and base_left is not None and key != base_key and layout != "side by side half":
            a = np.round(base_left * 65535).astype(int)
            b = np.round(left * 65535).astype(int)
            d = np.abs(a - b).max(axis=2)
            moved = GREY & (d > 0)
            r["greys moved against " + base_key] = int(moved.sum())
            r["of them next to a coloured pixel"] = int((moved & ADJ).sum())
            r["greys moved largest (16-bit levels)"] = int(d[moved].max()) if moved.any() else 0
            light = hue = 0.0
            ratios = []
            limited = 0
            off = 0.0
            for p in CHART["patches"]:
                if p["kind"] in ("ramp", "grey"):
                    continue
                ea = patch_centre(base_left, p["rect"])
                eb = patch_centre(left, p["rect"])
                la, lb = oklab(ea, prim), oklab(eb, prim)
                ca, cb = np.hypot(*la[1:]), np.hypot(*lb[1:])
                light = max(light, abs(lb[0] - la[0]))
                if ca > 0.02 and v > 0:
                    hue = max(hue, abs(float(cm.hue_diff(cm.hue_deg(la[1:]), cm.hue_deg(lb[1:])))))
                if ca > 0.02:
                    ratio = cb / ca
                    if v > 1 and ratio < v - 0.01:
                        limited += 1
                    else:
                        ratios.append(ratio)
                pred = predict(ea, prim, v)
                if np.all(pred > 0.05):
                    off = max(off, float(np.abs(pred - eb).max() * 65535))
            r.update({"Oklab lightness largest change": round(light, 5), "Oklab hue largest change (deg)": round(hue, 3),
                      "chroma ratio where the screen does not stop it": [round(min(ratios), 4), round(max(ratios), 4)] if ratios else None,
                      "patches the screen's range stopped": limited,
                      "largest difference from the prediction (16-bit levels, channels above 5 %)": round(off, 1)})
        if layout != "side by side half":
            r["ramp levels (grey, red ramp, green ramp; R, G, B)"] = [ramp_levels(left, n) for n in ("grey ramp", "red ramp", "green ramp")]
        if control is not None and key == "1":
            c = read_ppm(os.path.join(control, "chart-1.ppm"))
            r["bit-identical to the control's grab at 1 (%s)" % os.path.basename(control)] = bool(np.array_equal(c, img))
        if anaglyph_from is not None:
            src = os.path.join(anaglyph_from, "chart-%s.ppm" % key)
            if os.path.exists(src):
                two = read_ppm(src)
                best = None
                for name, (lm, rm) in (("modern", DUBOIS_MODERN), ("crt", DUBOIS_CRT)):
                    nits = 0.01 + 199.99 * cm.gamma22_decode(two)
                    mixed = np.einsum("ij,hwj->hwi", lm + rm, nits)
                    pred = cm.gamma22_encode(np.clip((np.maximum(mixed, 0) - 0.01) / 199.99, 0, 1))
                    diff = np.abs(pred - img)
                    inner = diff[2:-2, 2:-2]
                    score = (float(np.percentile(inner, 99.9) * 65535), float(inner.max() * 65535))
                    if best is None or score[0] < best[1][0]:
                        best = (name, score)
                r["anaglyph against the Dubois mix of the 2D grab at the same intensity"] = {
                    "matrices": best[0], "99.9th percentile difference (16-bit levels)": round(best[1][0], 1),
                    "largest difference (16-bit levels)": round(best[1][1], 1)}
        out["values"][key] = r
    return out


def main():
    args = sys.argv[1:]
    opts = {}
    for flag in ("--edid", "--control", "--anaglyph-from", "--json"):
        if flag in args:
            i = args.index(flag)
            opts[flag] = args[i + 1]
            del args[i:i + 2]
    prim = edid_primaries(opts["--edid"]) if "--edid" in opts else cm.BT709
    res = [measure_row(r, prim, opts.get("--control"), opts.get("--anaglyph-from")) for r in args]
    text = json.dumps(res, indent=1)
    print(text)
    if "--json" in opts:
        open(opts["--json"], "w").write(text)


if __name__ == "__main__":
    main()
