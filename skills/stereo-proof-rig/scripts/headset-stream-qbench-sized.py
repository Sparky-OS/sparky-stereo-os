#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""headset-stream-qbench-sized.py CONTENT.png SIZE FRAMES RATE CASE GRAPH OPTIONS: the quantiser line at one transmission size (row 1034,
continuation 21). The picture that goes into the encoder is the stream's canvas as KWin draws it since the area shrink:
each eye of a 1920x1080 phone (960x1080, the content panning PAN pixels a picture, one content pixel on one view pixel, as the
rig picture draws it) shrunk by area integration to SIZE's half, the two eyes side by side. It is encoded the way KPipeWire
does (RGBA frames into GRAPH, the encoder with OPTIONS), decoded, turned to RGB as FreeRDP's receiver does (full-range BT.709,
prim_internal.h's integers), and the left eye of the decoded picture and of the canvas are both enlarged bilinearly to the
panel's eye, as the receiver fits a smaller picture, before the accepted measure (16x16 blocks, BT.709 luma, a block counts
above 10 steps of 255): the measure headset-stream-measure-sized.py takes on a row's kept pictures.
BENCH_PRE: arguments before the input (a VA-API device); BENCH_STEP: measure every Nth frame after the first second;
BENCH_TMP: the scratch folder; BENCH_PAN: pixels a picture (4)."""
import json, os, subprocess, sys, tempfile, time
import numpy as np
from PIL import Image

content, size, frames, rate, case, graph, options = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5], sys.argv[6], sys.argv[7]
pan = int(os.environ.get("BENCH_PAN", "4"))
sw2, sh = map(int, size.split("x"))
sw = sw2 // 2
src = np.asarray(Image.open(content).convert("RGB")).astype(np.float64)
ch, cw = src.shape[:2]
ew, eh = 960, 1080  # the panel's eye: a 1920x1080 phone in its split-eye mode
assert ch == eh and cw % 2 == 0


def area_matrix(n_out, n_in, cyclic=False):
    """Rows: output pixels; columns: input pixels; each weight the share of the output pixel's footprint over that input
    pixel (area integration, as KWin's stereoAreaSample: every source pixel under an output pixel counts)."""
    m = np.zeros((n_out, n_in))
    scale = n_in / n_out
    for j in range(n_out):
        lo, hi = j * scale, (j + 1) * scale
        i = int(np.floor(lo))
        while i < hi - 1e-12:
            w = min(hi, i + 1) - max(lo, i)
            if w > 0:
                m[j, i % n_in if cyclic else min(i, n_in - 1)] += w / scale
            i += 1
    return m


# the vertical shrink once; the horizontal one per phase of the pan on the cyclic content (the eye is the first ew columns of
# the content rolled by n * pan, and ew * sw / ew lands on the output grid at every size of the ladder)
scale_x = sw / ew
assert abs(cw * scale_x - round(cw * scale_x)) < 1e-9, "the content's width must land on the output grid"
period = 1
while abs(period * pan * scale_x - round(period * pan * scale_x)) > 1e-9:
    period += 1
step_out = int(round(period * pan * scale_x))
wy = area_matrix(sh, eh)
wx = area_matrix(int(round(cw * scale_x)), cw, cyclic=True)
vert = np.tensordot(wy, src, axes=(1, 0))
phases = [np.moveaxis(np.tensordot(np.roll(vert, -k * pan, axis=1), wx, axes=(1, 1)), 2, 1) for k in range(period)]


phases8 = [np.clip(np.rint(p), 0, 255).astype(np.uint8) for p in phases]
wout = phases[0].shape[1]


def eye_at(n):
    q, k = divmod(n, period)
    return phases[k][:, (np.arange(sw) + q * step_out) % wout]


def canvas(n):
    q, k = divmod(n, period)
    e = phases8[k][:, (np.arange(sw) + q * step_out) % wout]
    rgba = np.empty((sh, sw2, 4), np.uint8)
    rgba[:, :sw, :3] = e
    rgba[:, sw:, :3] = e
    rgba[..., 3] = 255
    return rgba


out = tempfile.mkdtemp(prefix="qbs-", dir=os.environ.get("BENCH_TMP", "/tmp"))
stream = os.path.join(out, "s.mkv")
cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y"] + os.environ.get("BENCH_PRE", "").split() + [
    "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{sw2}x{sh}", "-r", str(rate), "-i", "-", "-vf", graph] + options.split() + ["-r", str(rate), stream]
t0 = time.monotonic()
enc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
for n in range(frames):
    enc.stdin.write(canvas(n).tobytes())
enc.stdin.close()
_, status, usage = os.wait4(enc.pid, 0)
rc = os.waitstatus_to_exitcode(status)
cpu = round(usage.ru_utime + usage.ru_stime, 2)
if rc != 0:
    print(json.dumps({"case": case, "size": size, "error": f"encoder exit {rc}"}))
    sys.exit(1)
bytes_ = os.path.getsize(stream)
dec = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", stream, "-f", "rawvideo", "-pix_fmt", "yuv420p", "-"], stdout=subprocess.PIPE)


def luma(a):
    a = a.astype(np.float32)
    return 0.2126 * a[..., 0] + 0.7152 * a[..., 1] + 0.0722 * a[..., 2]


def freerdp_rgb(y, u, v, h, w):
    u = np.repeat(np.repeat(u, 2, 0), 2, 1)[:h, :w].astype(np.int32) - 128
    v = np.repeat(np.repeat(v, 2, 0), 2, 1)[:h, :w].astype(np.int32) - 128
    y = y.astype(np.int32) * 256
    r = (y + 403 * v) >> 8
    g = (y - 48 * u - 120 * v) >> 8
    b = (y + 475 * u) >> 8
    return np.clip(np.stack([r, g, b], -1), 0, 255).astype(np.uint8)


def to_panel(eye_rgb):
    # the receiver fits a smaller eye into the panel's eye by one factor, bilinearly (the iPhone app's sws_scale pass)
    if eye_rgb.shape[:2] == (eh, ew):
        return luma(eye_rgb)
    f = min(ew / sw, eh / sh)
    fw, fh = round(sw * f), round(sh * f)
    big = np.asarray(Image.fromarray(eye_rgb).resize((fw, fh), Image.BILINEAR))
    ref = np.zeros((eh, ew), np.float32)
    y0, x0 = (eh - fh) // 2, (ew - fw) // 2
    ref[y0:y0 + fh, x0:x0 + fw] = luma(big)
    return ref


ysz, csz = sw2 * sh, (sw2 // 2) * (sh // 2)
shares, n = [], 0
stepn = int(os.environ.get("BENCH_STEP", "1"))
while True:
    buf = dec.stdout.read(ysz + 2 * csz)
    if len(buf) < ysz + 2 * csz:
        break
    a = np.frombuffer(buf, np.uint8)
    y = a[:ysz].reshape(sh, sw2)
    u = a[ysz:ysz + csz].reshape(sh // 2, sw2 // 2)
    v = a[ysz + csz:].reshape(sh // 2, sw2 // 2)
    if n >= rate and (n - rate) % stepn == 0:
        rgb = freerdp_rgb(y, u, v, sh, sw2)
        d = np.abs(to_panel(np.ascontiguousarray(rgb[:, :sw])) - to_panel(canvas(n)[:, :sw, :3]))
        bh, bw = eh // 16, ew // 16
        blocks = d[:bh * 16, :bw * 16].reshape(bh, 16, bw, 16).max(axis=(1, 3))
        shares.append(float((blocks > 10).mean() * 100))
    n += 1
dec.wait()
s = sorted(shares)
pick = lambda q: round(s[min(len(s) - 1, int(q * len(s)))], 2) if s else None
print(json.dumps({"case": case, "size": size, "frames": n, "rate": rate, "pan": pan, "mbps": round(bytes_ * 8 / (n / rate) / 1e6, 2),
                  "kbPerPicture": round(bytes_ / max(1, n) / 1000, 1), "share10": {"median": pick(0.5), "p90": pick(0.9), "max": s[-1] if s else None},
                  "measured": len(s), "seconds": round(time.monotonic() - t0, 1), "encoderCpuSeconds": cpu}))
