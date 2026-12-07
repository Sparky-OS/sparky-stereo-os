#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""headset-stream-qbench.py CONTENT.png PAN FRAMES RATE CASE GRAPH OPTIONS: encode a panning picture the way KPipeWire does (RGBA
frames into an FFmpeg filter graph, then the encoder with these options), decode it, convert the decoded 4:2:0 to RGB the way
FreeRDP's receiver does (full-range BT.709, prim_internal.h's integers) and give the accepted artifact measure (16x16 blocks,
BT.709 luma, a block counts above 10 steps of 255) per measured frame against the source; one JSON line with the Mbit/s.
BENCH_PRE: arguments before the input (a VA-API device: -init_hw_device vaapi=va:/dev/dri/renderD128 -filter_hw_device va);
BENCH_STEP: measure every Nth frame after the first second; BENCH_TMP: the scratch folder. A quantiser line is read with a low
VBR target (1 Mbit/s) so -qmax binds every picture (row 1034, continuation 17)."""
import json, os, subprocess, sys, tempfile, time
import numpy as np
from PIL import Image
content, pan, frames, rate, case, graph, options = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5], sys.argv[6], sys.argv[7]
src = np.asarray(Image.open(content).convert("RGBA"))
h, w = src.shape[:2]
out = tempfile.mkdtemp(prefix="qb-", dir=os.environ.get("BENCH_TMP", "/tmp"))
stream = os.path.join(out, "s.mkv")
cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y"] + os.environ.get("BENCH_PRE", "").split() + ["-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{w}x{h}", "-r", str(rate), "-i", "-",
       "-vf", graph] + options.split() + ["-r", str(rate), stream]
t0 = time.monotonic()
enc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
def frame(n):
    return np.roll(src, -pan * n, axis=1)
for n in range(frames):
    enc.stdin.write(frame(n).tobytes())
enc.stdin.close()
_, status, usage = os.wait4(enc.pid, 0); enc.returncode = rc = os.waitstatus_to_exitcode(status)
cpu = round(usage.ru_utime + usage.ru_stime, 2)
if rc != 0:
    print(json.dumps({"case": case, "error": f"encoder exit {rc}"})); sys.exit(1)
size = os.path.getsize(stream)
probe = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=profile,pix_fmt,color_range,color_space,color_primaries,color_transfer",
                        "-of", "json", stream], capture_output=True, text=True).stdout
dec = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", stream, "-f", "rawvideo", "-pix_fmt", "yuv420p", "-"], stdout=subprocess.PIPE)
def luma(a):
    a = a.astype(np.float32)
    return 0.2126 * a[..., 0] + 0.7152 * a[..., 1] + 0.0722 * a[..., 2]
def freerdp_rgb(y, u, v):
    u = np.repeat(np.repeat(u, 2, 0), 2, 1)[:h, :w].astype(np.int32) - 128
    v = np.repeat(np.repeat(v, 2, 0), 2, 1)[:h, :w].astype(np.int32) - 128
    y = y.astype(np.int32) * 256
    r = (y + 403 * v) >> 8; g = (y - 48 * u - 120 * v) >> 8; b = (y + 475 * u) >> 8
    return np.clip(np.stack([r, g, b], -1), 0, 255).astype(np.uint8)
ysz, csz = w * h, (w // 2) * (h // 2)
shares, bg = [], None
n = 0
while True:
    buf = dec.stdout.read(ysz + 2 * csz)
    if len(buf) < ysz + 2 * csz:
        break
    a = np.frombuffer(buf, np.uint8)
    y = a[:ysz].reshape(h, w); u = a[ysz:ysz + csz].reshape(h // 2, w // 2); v = a[ysz + csz:].reshape(h // 2, w // 2)
    rgb = freerdp_rgb(y, u, v)
    if n >= rate and (n - rate) % int(os.environ.get("BENCH_STEP", "1")) == 0:
        d = np.abs(luma(rgb) - luma(frame(n)[..., :3]))
        bh, bw = h // 16, w // 16
        blocks = d[:bh * 16, :bw * 16].reshape(bh, 16, bw, 16).max(axis=(1, 3))
        shares.append(float((blocks > 10).mean() * 100))
        if bg is None:
            bg = {"decoded": rgb[8, 8].tolist(), "source": frame(n)[8, 8, :3].tolist()}
    n += 1
dec.wait()
s = sorted(shares)
pick = lambda q: round(s[min(len(s) - 1, int(q * len(s)))], 2) if s else None
print(json.dumps({"case": case, "frames": n, "rate": rate, "pan": pan, "mbps": round(size * 8 / (n / rate) / 1e6, 2), "share10": {"median": pick(0.5), "p90": pick(0.9), "max": s[-1] if s else None},
                  "pixel8x8": bg, "probe": json.loads(probe or "{}").get("streams", [{}])[0], "seconds": round(time.monotonic() - t0, 1), "encoderCpuSeconds": cpu}))
