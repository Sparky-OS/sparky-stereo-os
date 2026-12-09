#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""headset-stream-measure-sized.py ROW CONTENT.png PAN [--skip N] [--after-take T] [--before-take T] [--single-sample] [--calibration-line]: the accepted artifact measure (MEASURE.md: 16x16 blocks,
BT.709 luma, a block counts when a pixel is off by more than 10 steps) on a row's kept pictures at the transmission size
each was SENT at, against the picture that went into the encoder: the rig picture's source view (as
headset-stream-measure.py redraws it) shrunk to the sent eye as KWin shrinks it (area integration, KWin +stereo3d75 and later;
--single-sample for KWin +stereo3d73 and +stereo3d74, which took one bilinear sample per pixel), then enlarged bilinearly to the
panel's eye as the receiver fits it (HevcDecoder: one sws_scale pass per eye, SWS_BILINEAR). The sent size of each kept
picture is the encoder's last rebuild before it was taken (server.log and receiver-frames.log share the boot clock); takes
within a second after a rebuild are left out. Row 1034, continuation 20; --start WxH names the first size (the panel's picture).
--calibration-line (continuation 22): leave out the block rows under KRdp's "Calibrating auto resolution" line, which stands
in the stream while a calibration measures (krdp_headset_osd: anchored to the bottom an eighth of the screen's height above
the edge, two lines of a twenty-fourth of its height and half a line of padding above and below; one block of margin each
side): without it every picture taken during the windows counts the line's own text as off (12 % of a 1080-line eye)."""
import argparse, glob, json, os, re, statistics
import numpy as np
from PIL import Image
p = argparse.ArgumentParser()
p.add_argument('row'); p.add_argument('content'); p.add_argument('pan', type=int)
p.add_argument('--skip', type=int, default=120); p.add_argument('--after-take', type=int, default=0)
p.add_argument('--before-take', type=int, default=0)  # only takes before this one (a calibration's windows)
p.add_argument('--start', default='')  # the receiver's first size, WxH (default the panel's)
p.add_argument('--single-sample', action='store_true')  # KWin +stereo3d73 and +stereo3d74's shrink, one bilinear sample a pixel
p.add_argument('--calibration-line', action='store_true')  # leave out the calibrating line's band (pictures taken during a calibration)
a = p.parse_args()
content = np.asarray(Image.open(a.content).convert('RGB')); ch, cw = content.shape[:2]
luma = lambda x: 0.2126 * x[..., 0] + 0.7152 * x[..., 1] + 0.0722 * x[..., 2]
def source(n, w, h):
    view = np.empty((h, w, 3), np.uint8); view[:] = (20, 24, 28)
    cols = (np.arange(w) + n * a.pan) % cw
    view[:min(h, ch)] = content[:min(h, ch)][:, cols]
    side = h // 10
    for i in range(4):
        level = ((n >> (3 * i)) & 7) * 36
        x0, y0 = side // 2 + i * side * 3 // 2, side // 2
        view[y0:y0 + side, x0:x0 + side] = level
    return view
# the sent size of each take: the encoder's last rebuild before the take (server.log's boot-clock stamps, the clock of
# receiver-frames.log); takes within a second after a rebuild are left out (the key frame and the frames in flight)
server = open(os.path.join(a.row, 'server.log'), errors='replace').read()
changes = [(float(t), (int(w), int(h))) for t, w, h in re.findall(r'^\[\s*([\d.]+)\][^\n]*Source size changed from QSize\(\d+, \d+\) to QSize\((\d+), (\d+)\)', server, re.M)]
takes = {}
for l in open(os.path.join(a.row, 'receiver-frames.log')):
    f = l.split()
    if len(f) == 4 and f[3].isdigit():
        takes[int(f[0])] = int(f[3]) / 1e9
def sent_at(t):
    size = tuple(map(int, a.start.split('x'))) if a.start else None
    when = takes.get(t)
    if when is None:
        return size, True
    near = False
    for c, s in changes:
        if when >= c:
            size = s
            near = when - c < 1.0
    return size, near
def area(n_out, n_in):
    # each output pixel's footprint over the input pixels, weighted by overlap (every source pixel under it counts)
    m = np.zeros((n_out, n_in), np.float32)
    scale = n_in / n_out
    for j in range(n_out):
        lo, hi = j * scale, (j + 1) * scale
        i = int(np.floor(lo))
        while i < hi - 1e-9 and i < n_in:
            m[j, i] = (min(hi, i + 1) - max(lo, i)) / scale
            i += 1
    return m
def shrink(src, sw, sh):
    # KWin's shrink into the stream's canvas: area integration since KWin +stereo3d75 (Daniel, 2026-10-22, "agreed"; row
    # 1034, continuation 21: a still photograph at 640x360 counts 0 % against this reference on +75)
    if not a.single_sample:
        return (area(sh, src.shape[0]) @ src @ area(sw, src.shape[1]).T).astype(np.float32)
    # +73 and +74: one bilinear sample at each output pixel's centre (GL_LINEAR): at a half the 2x2 mean, at a third the
    # middle pixel of each 3x3 (an area mean there counted 62.7 % of a still photograph's blocks, this sample 0 %; row 1034,
    # continuation 20, row c20-m-nv-hevc-still640)
    h, w = src.shape
    def taps(n_out, n_in):
        x = (np.arange(n_out) + 0.5) * n_in / n_out - 0.5
        x0 = np.clip(np.floor(x).astype(int), 0, n_in - 1); x1 = np.clip(x0 + 1, 0, n_in - 1)
        return x0, x1, (x - np.floor(x)).astype(np.float32)
    y0, y1, fy = taps(sh, h); x0, x1, fx = taps(sw, w)
    rows = src[y0] * (1 - fy)[:, None] + src[y1] * fy[:, None]
    return (rows[:, x0] * (1 - fx) + rows[:, x1] * fx).astype(np.float32)

def shares(d):
    bh, bw = d.shape[0] // 16, d.shape[1] // 16
    blocks = d[:bh * 16, :bw * 16].reshape(bh, 16, bw, 16).max(axis=(1, 3))
    if a.calibration_line:
        h = d.shape[0]
        font = max(14, h // 24)
        bottom = h - h // 8
        top = bottom - round(3 * font * 1.2)
        keep = [i for i in range(bh) if (i + 1) * 16 <= top - 16 or i * 16 >= bottom + 16]
        blocks = blocks[keep]
    return [round(float((blocks > t).mean() * 100), 2) for t in (6, 10, 16)]
rows = []
for path in sorted(glob.glob(os.path.join(a.row, 'taken-*-frame-*-*.ppm')), key=lambda s: int(re.search(r'taken-(\d+)', s).group(1))):
    taken, left, right = map(int, re.search(r'taken-(\d+)-frame-(-?\d+)-(-?\d+)\.ppm$', path).groups())
    if left != right or left < a.skip or taken < a.after_take or (a.before_take and taken >= a.before_take):
        continue
    pic = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    ph, pw = pic.shape[:2]; ew = pw // 2
    size, near = sent_at(taken)
    if near:
        continue
    src = luma(source(left, ew, ph).astype(np.float32))
    if size is None or (size[0] // 2, size[1]) == (ew, ph):
        ref = src; sent = f'{pw}x{ph}'
    else:
        sw, sh = size[0] // 2, size[1]
        f = min(ew / sw, ph / sh); fw, fh = round(sw * f), round(sh * f)
        small = Image.fromarray(shrink(src, sw, sh))
        big = np.asarray(small.resize((fw, fh), Image.BILINEAR))
        ref = np.full((ph, ew), float(luma(np.array([[0, 0, 0]], np.float32))[0]), np.float32)
        y0, x0 = (ph - fh) // 2, (ew - fw) // 2
        ref[y0:y0 + fh, x0:x0 + fw] = big; sent = f'{size[0]}x{size[1]}'
    s = shares(np.abs(luma(pic[:, :ew]) - ref))
    rows.append({'taken': taken, 'frame': left, 'sent': sent, 'share6': s[0], 'share10': s[1], 'share16': s[2]})
out = {}
for sent in sorted({r['sent'] for r in rows}):
    v = sorted(r['share10'] for r in rows if r['sent'] == sent)
    out[sent] = {'pictures': len(v), 'median': round(statistics.median(v), 2), 'p90': v[min(len(v) - 1, int(len(v) * 0.9))], 'max': v[-1]}
print(json.dumps({'row': os.path.basename(os.path.normpath(a.row)), 'content': os.path.basename(a.content), 'bySentSize': out, 'perPicture': rows}))
