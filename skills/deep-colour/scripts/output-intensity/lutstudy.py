"""Row 687 milestone 2: can a 3D table stand in for the shader's step? Vectorised model of applyOutputIntensity()
(colourmodel.apply_kwin, double) against a table of it sampled at N^3 points of the gamma 2.2 encoded blending space,
looked up trilinearly (what GL_LINEAR on a 3D texture does) or tetrahedrally (what KMS 3D LUT colorops do), with the
table's entries kept in double, float32 or float16 (KWin's GlLookUpTable3D uses GL_RGBA16F).
Errors: the encoded output's distance from the shader's, in levels of 8, 10, 12 and 16 bits; the chroma ratio and hue
shift in Oklab against the shader's; split by whether the shader held the scale (the gamut hold above 1)."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import colourmodel as cm

M = cm.OK_M1 @ cm.bradford(cm.BT709["w"], cm.D65) @ cm.to_xyz_matrix(cm.BT709)
M = M / (M @ np.ones(3))[:, None]
MINV = np.linalg.inv(M)
M2INV = np.linalg.inv(cm.OK_M2)


def step(lin, s, iterations=10):
    """lin: (n,3) relative linear; returns (stepped, held mask)"""
    lab = (cm.OK_M2 @ np.cbrt(lin @ M.T).T).T
    grey = lab[:, 1] ** 2 + lab[:, 2] ** 2 < 4.0e-10

    def rel(l):
        lms = (M2INV @ l.T).T
        return (lms ** 3) @ MINV.T

    base = rel(lab)

    def at(f):
        l2 = lab.copy()
        l2[:, 1] *= f
        l2[:, 2] *= f
        return lin + rel(l2) - base

    def inside(v):
        return np.all(v >= -1e-5, axis=1) & np.all(v <= 1 + 1e-5, axis=1)

    out = at(np.full(len(lin), s))
    held = np.zeros(len(lin), bool)
    if s > 1:
        held = ~inside(out)
        if held.any():
            lo = np.ones(held.sum())
            hi = np.full(held.sum(), s)
            sub = lin[held]
            for _ in range(iterations):
                mid = (lo + hi) / 2
                l2 = lab[held].copy()
                l2[:, 1] *= mid
                l2[:, 2] *= mid
                ok = inside(sub + rel(l2) - base[held])
                lo = np.where(ok, mid, lo)
                hi = np.where(ok, hi, mid)
            l2 = lab[held].copy()
            l2[:, 1] *= lo
            l2[:, 2] *= lo
            out[held] = sub + rel(l2) - base[held]
    out[grey] = lin[grey]
    return out, held


def enc(x):
    return np.sign(x) * np.abs(x) ** (1 / 2.2)


def dec(x):
    return np.sign(x) * np.abs(x) ** 2.2


def table(n, s, dtype):
    g = np.linspace(0, 1, n)
    b, gg, r = np.meshgrid(g, g, g, indexing="ij")
    pts = np.stack([r.ravel(), gg.ravel(), b.ravel()], axis=1)
    out, _ = step(dec(pts), s)
    return enc(out).astype(dtype).astype(np.float64).reshape(n, n, n, 3)  # [b][g][r]


def look(t, c, tetra):
    n = t.shape[0]
    p = np.clip(c, 0, 1) * (n - 1)
    i0 = np.minimum(np.floor(p).astype(int), n - 2)
    f = p - i0
    def at(dr, dg, db):
        return t[i0[:, 2] + db, i0[:, 1] + dg, i0[:, 0] + dr]
    if not tetra:
        out = 0
        for dr in (0, 1):
            for dg in (0, 1):
                for db in (0, 1):
                    w = (f[:, 0] if dr else 1 - f[:, 0]) * (f[:, 1] if dg else 1 - f[:, 1]) * (f[:, 2] if db else 1 - f[:, 2])
                    out = out + w[:, None] * at(dr, dg, db)
        return out
    fr, fg, fb = f[:, 0:1], f[:, 1:2], f[:, 2:3]
    c000, c111 = at(0, 0, 0), at(1, 1, 1)
    out = np.zeros_like(c000)
    cases = [
        ((fr >= fg) & (fg >= fb), lambda: (1 - fr) * c000 + (fr - fg) * at(1, 0, 0) + (fg - fb) * at(1, 1, 0) + fb * c111),
        ((fr >= fb) & (fb > fg), lambda: (1 - fr) * c000 + (fr - fb) * at(1, 0, 0) + (fb - fg) * at(1, 0, 1) + fg * c111),
        ((fb > fr) & (fr >= fg), lambda: (1 - fb) * c000 + (fb - fr) * at(0, 0, 1) + (fr - fg) * at(1, 0, 1) + fg * c111),
        ((fg > fr) & (fr >= fb), lambda: (1 - fg) * c000 + (fg - fr) * at(0, 1, 0) + (fr - fb) * at(1, 1, 0) + fb * c111),
        ((fg >= fb) & (fb > fr), lambda: (1 - fg) * c000 + (fg - fb) * at(0, 1, 0) + (fb - fr) * at(0, 1, 1) + fr * c111),
        ((fb > fg) & (fg > fr), lambda: (1 - fb) * c000 + (fb - fg) * at(0, 0, 1) + (fg - fr) * at(0, 1, 1) + fr * c111),
    ]
    done = np.zeros(len(c), bool)
    for mask, fn in cases:
        m = mask[:, 0] & ~done
        out[m] = fn()[m]
        done |= m
    return out


def oklab(lin):
    return (cm.OK_M2 @ np.cbrt(np.maximum(lin, 0) @ M.T).T).T


rng = np.random.default_rng(687)
chart = np.array([cm.gamma22_encode(lin) for _, lin, _ in cm.chart_linear(cm.BT709)])
samples = np.concatenate([chart, rng.random((20000, 3)),
                          np.stack([np.linspace(0, 1, 257)] * 3, axis=1)])  # greys last
greys = np.zeros(len(samples), bool)
greys[-257:] = True
lin_in = dec(samples)
print("samples: %d (the chart's %d patches, 20000 random, 257 greys)" % (len(samples), len(chart)))
for s in (0.0, 0.5, 1.5, 2.0):
    ref, held = step(lin_in, s)
    ref_enc = enc(ref)
    lab_in, lab_ref = oklab(lin_in), oklab(ref)
    for n in (17, 33, 65):
        for dname, dt in (("f16", np.float16), ("f32", np.float32)):
            t = table(n, s, dt)
            for tetra in (False, True):
                if dname == "f16" and tetra:
                    continue
                c = samples.copy()
                got_enc = look(t, c, tetra)
                got_enc[greys] = samples[greys] if True else got_enc[greys]
                err = np.abs(got_enc - ref_enc).max(axis=1)
                lab_got = oklab(dec(got_enc))
                cin = np.hypot(lab_in[:, 1], lab_in[:, 2])
                cref = np.hypot(lab_ref[:, 1], lab_ref[:, 2])
                cgot = np.hypot(lab_got[:, 1], lab_got[:, 2])
                coloured = cin > 0.02
                hue = np.degrees(np.abs(np.angle(np.exp(1j * (np.arctan2(lab_got[:, 2], lab_got[:, 1]) - np.arctan2(lab_ref[:, 2], lab_ref[:, 1]))))))
                line = "s %.1f %2d^3 %s %s:" % (s, n, dname, "tetra" if tetra else "tri  ")
                for part, mask in (("free", ~held & ~greys), ("held", held)):
                    if mask.sum() == 0:
                        continue
                    e = err[mask] * 65535
                    line += " | %s n=%d max %.0f p99 %.0f med %.1f (16-bit levels; 10-bit max %.1f, 8-bit max %.2f)" % (
                        part, mask.sum(), e.max(), np.percentile(e, 99), np.median(e), e.max() / 64, e.max() / 257)
                m = coloured & ~greys
                with np.errstate(divide="ignore", invalid="ignore"):
                    ratio = cgot[m] / np.where(cref[m] > 1e-6, cref[m], np.nan)
                line += " | chroma/shader %.4f..%.4f hue max %.2f deg" % (np.nanmin(ratio), np.nanmax(ratio), hue[m & (cref > 0.02)].max() if (m & (cref > 0.02)).any() else 0)
                print(line, flush=True)
