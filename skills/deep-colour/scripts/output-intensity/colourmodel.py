"""Colour model for row 687: the chart, KWin's output conversion with a colour intensity, and the measures.

Everything here is plain arithmetic from published definitions:
- the ColorChecker Classic (after November 2014) CIELAB D50 values, X-Rite (2016), as colour-science ships them
  (colour/characterisation/datasets/colour_checkers/chromaticity_coordinates.py, commit 094a45cb);
- CIELAB from XYZ (CIE 15:2004), the Bradford adaptation KWin uses (core/colorspace.cpp chromaticAdaptationMatrix);
- the RGB to XYZ matrix from primaries and white, as KWin builds it (Colorimetry::calculateToXYZMatrix);
- Oklab (Bjorn Ottosson, 2020, https://bottosson.github.io/posts/oklab/).
"""
import numpy as np

CHART_LAB_D50 = [
    ("dark skin", [37.54, 14.37, 14.92]), ("light skin", [64.66, 19.27, 17.5]), ("blue sky", [49.32, -3.82, -22.54]),
    ("foliage", [43.46, -12.74, 22.72]), ("blue flower", [54.94, 9.61, -24.79]), ("bluish green", [70.48, -32.26, -0.37]),
    ("orange", [62.73, 35.83, 56.5]), ("purplish blue", [39.43, 10.75, -45.17]), ("moderate red", [50.57, 48.64, 16.67]),
    ("purple", [30.1, 22.54, -20.87]), ("yellow green", [71.77, -24.13, 58.19]), ("orange yellow", [71.51, 18.24, 67.37]),
    ("blue", [28.37, 15.42, -49.8]), ("green", [54.38, -39.72, 32.27]), ("red", [42.43, 51.05, 28.62]),
    ("yellow", [81.8, 2.67, 80.41]), ("magenta", [50.63, 51.28, -14.12]), ("cyan", [49.57, -29.71, -28.32]),
    ("white 9.5", [95.19, -1.03, 2.93]), ("neutral 8", [81.29, -0.57, 0.44]), ("neutral 6.5", [66.89, -0.75, -0.06]),
    ("neutral 5", [50.76, -0.13, 0.14]), ("neutral 3.5", [35.63, -0.46, -0.48]), ("black 2", [20.64, 0.07, -0.46]),
]

# xy of the white points: ICC D50 as colour-science names it, D65 as KWin's BT709 has it
D50 = (0.3457, 0.3585)
D65 = (0.3127, 0.3290)
BT709 = {"r": (0.64, 0.33), "g": (0.30, 0.60), "b": (0.15, 0.06), "w": D65}
# Display P3 (a wide-gamut screen that declares its colours)
P3 = {"r": (0.680, 0.320), "g": (0.265, 0.690), "b": (0.150, 0.060), "w": D65}


def xy_to_XYZ(xy, Y=1.0):
    x, y = xy
    return np.array([x / y * Y, Y, (1 - x - y) / y * Y])


def to_xyz_matrix(prim):
    r, g, b = (xy_to_XYZ(prim[k]) for k in "rgb")
    m = np.column_stack([r, g, b])
    scale = np.linalg.solve(m, xy_to_XYZ(prim["w"]))
    return m * scale


BRADFORD = np.array([[0.8951, 0.2664, -0.1614], [-0.7502, 1.7135, 0.0367], [0.0389, -0.0685, 1.0296]])


def bradford(src_xy, dst_xy):
    s = BRADFORD @ xy_to_XYZ(src_xy)
    d = BRADFORD @ xy_to_XYZ(dst_xy)
    return np.linalg.inv(BRADFORD) @ np.diag(d / s) @ BRADFORD


def lab_to_xyz(lab, white_xy):
    L, a, b = lab
    fy = (L + 16) / 116
    fx = fy + a / 500
    fz = fy - b / 200
    eps, kappa = 216 / 24389, 24389 / 27

    def finv(f):
        return f ** 3 if f ** 3 > eps else (116 * f - 16) / kappa

    yr = ((L + 16) / 116) ** 3 if L > kappa * eps else L / kappa
    return np.array([finv(fx), yr, finv(fz)]) * xy_to_XYZ(white_xy)


def xyz_to_lab(xyz, white_xy):
    w = xy_to_XYZ(white_xy)
    r = np.asarray(xyz, dtype=float) / w
    eps, kappa = 216 / 24389, 24389 / 27
    f = np.where(r > eps, np.cbrt(r), (kappa * r + 16) / 116)
    return np.array([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])]).T


OK_M1 = np.array([[0.8189330101, 0.3618667424, -0.1288597137], [0.0329845436, 0.9293118715, 0.0361456387],
                  [0.0482003018, 0.2643662691, 0.6338517070]])
OK_M2 = np.array([[0.2104542553, 0.7936177850, -0.0040720468], [1.9779984951, -2.4285922050, 0.4505937099],
                  [0.0259040371, 0.7827717662, -0.8086757660]])


def xyz_to_oklab(xyz):
    lms = np.cbrt(np.asarray(xyz, dtype=float) @ OK_M1.T)
    return lms @ OK_M2.T


def hue_deg(ab):
    ab = np.asarray(ab, dtype=float)
    return np.degrees(np.arctan2(ab[..., 1], ab[..., 0])) % 360


def hue_diff(h1, h2):
    d = (np.asarray(h2) - np.asarray(h1) + 180) % 360 - 180
    return d


def chart_linear(prim=BT709):
    """The chart's patches as linear RGB of a screen with these primaries (D65), clipped to [0, 1]."""
    m = np.linalg.inv(to_xyz_matrix(prim))
    adapt = bradford(D50, prim["w"])
    out = []
    for name, lab in CHART_LAB_D50:
        rgb = m @ (adapt @ lab_to_xyz(lab, D50))
        out.append((name, np.clip(rgb, 0, 1), rgb))
    return out


def intensity_matrix(prim, s):
    """KWin's intensity in linear light: every colour mixed with the grey of its own luminance (the Y row of the
    container's RGB to XYZ matrix), s = 1 unchanged, 0 grey, above 1 away from grey."""
    w = to_xyz_matrix(prim)[1]
    return s * np.eye(3) + (1 - s) * np.outer(np.ones(3), w)


def gamma22_encode(lin):
    return np.power(np.clip(lin, 0, None), 1 / 2.2)


def gamma22_decode(enc):
    return np.power(np.clip(enc, 0, None), 2.2)


def apply(prim, s, lin):
    return np.clip(intensity_matrix(prim, s) @ lin, 0, 1)


def oklab_to_xyz(lab):
    lms = np.asarray(lab, dtype=float) @ np.linalg.inv(OK_M2).T
    return (lms ** 3) @ np.linalg.inv(OK_M1).T


def apply_oklab(prim, s, lin, iterations=12):
    """The intensity as a chroma scale in Oklab (lightness and hue kept), with a hue-keeping gamut clip: when the
    scaled colour leaves the screen's gamut, the largest chroma between the original's and the scaled one that fits
    is taken (a bisection)."""
    m = to_xyz_matrix(prim)
    minv = np.linalg.inv(m)
    lab = xyz_to_oklab(m @ lin)

    def rgb_for(f):
        return minv @ oklab_to_xyz(np.array([lab[0], lab[1] * f, lab[2] * f]))

    rgb = rgb_for(s)
    if np.all(rgb >= -1e-6) and np.all(rgb <= 1 + 1e-6):
        return np.clip(rgb, 0, 1)
    lo, hi = min(1.0, s), s
    for _ in range(iterations):
        mid = (lo + hi) / 2
        c = rgb_for(mid)
        if np.all(c >= -1e-6) and np.all(c <= 1 + 1e-6):
            lo = mid
        else:
            hi = mid
    return np.clip(rgb_for(lo), 0, 1)


# ICtCp (ITU-R BT.2100): RGB of BT.2020 to LMS, PQ, then the ICtCp matrix; absolute luminance in nits
BT2020 = {"r": (0.708, 0.292), "g": (0.170, 0.797), "b": (0.131, 0.046), "w": D65}
LMS_FROM_2020 = np.array([[1688, 2146, 262], [683, 2951, 462], [99, 309, 3688]]) / 4096
ICTCP = np.array([[2048, 2048, 0], [6610, -13613, 7003], [17933, -17390, -543]]) / 4096


def pq_inverse_eotf(nits):
    m1, m2, c1, c2, c3 = 2610 / 16384, 2523 / 4096 * 128, 3424 / 4096, 2413 / 4096 * 32, 2392 / 4096 * 32
    y = np.clip(np.asarray(nits, dtype=float) / 10000, 0, 1) ** m1
    return ((c1 + c2 * y) / (1 + c3 * y)) ** m2


def xyz_to_ictcp(xyz, white_nits=203.0):
    rgb2020 = np.linalg.inv(to_xyz_matrix(BT2020)) @ np.asarray(xyz, dtype=float)
    lms = LMS_FROM_2020 @ (rgb2020 * white_nits)
    return ICTCP @ pq_inverse_eotf(lms)


def apply_kwin(prim, s, lin, iterations=10):
    """Exactly the steps of applyOutputIntensity() in KWin's colormanagement.glsl (row 687), in double: the screen's
    linear RGB (its white adapted to D65) to Oklab's LMS with the white made equal LMS, the chroma scaled, only the change
    added to the colour, and above 1 the largest scale that keeps the colour in [0, 1] (bisection, `iterations` steps)."""
    m = OK_M1 @ to_xyz_matrix(BT709) @ np.linalg.inv(to_xyz_matrix(BT709)) @ bradford(prim["w"], D65) @ to_xyz_matrix(prim)
    m = m / (m @ np.ones(3))[:, None]
    minv = np.linalg.inv(m)
    lab = OK_M2 @ np.cbrt(m @ lin)
    if lab[1] ** 2 + lab[2] ** 2 < 4.0e-10:
        return lin

    def rel(l):
        lms = np.linalg.inv(OK_M2) @ l
        return minv @ (lms ** 3)

    base = rel(lab)

    def at(f):
        return lin + rel(np.array([lab[0], lab[1] * f, lab[2] * f])) - base

    def inside(v):
        return np.all(v >= -1e-5) and np.all(v <= 1 + 1e-5)

    result = at(s)
    if s > 1 and not inside(result):
        lo, hi = 1.0, s
        for _ in range(iterations):
            mid = (lo + hi) / 2
            if inside(at(mid)):
                lo = mid
            else:
                hi = mid
        result = at(lo)
    return result
