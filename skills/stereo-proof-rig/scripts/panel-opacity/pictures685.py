#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# pictures685.py OUT CASE... : the pictures of queue row 685 for a person to compare with his own screen: from each 3D
# row's pic-*.png (both eyes side by side, left eye first, 1920 wide each) the taskbar's band (the bottom 240 rows) and,
# where the look has a top bar, its band (the top 120 rows), as a marked pair NAME.pns and the left eye's plain NAME.png.
# The mark is PNG's sTER chunk, mode 1 (divergent-fused, left eye first; PNG Extensions 1.4.0 section 3.6, which asks a
# width divisible by 16), put before the first IDAT as the stereo-proof-rig skill's mark_pns.py puts it; each file is
# read back chunk by chunk.
import io
import os
import struct
import sys
import zlib

from PIL import Image


def chunks(data):
    pos, out = 8, []
    while pos < len(data):
        n, = struct.unpack(">I", data[pos:pos + 4])
        out.append((data[pos + 4:pos + 8], data[pos:pos + 12 + n]))
        pos += 12 + n
    return out


def marked(img):
    buf = io.BytesIO()
    img.save(buf, "PNG")
    data = buf.getvalue()
    assert img.width % 16 == 0, "sTER needs a width divisible by 16"
    ster = struct.pack(">I", 1) + b"sTER" + b"\x01" + struct.pack(">I", zlib.crc32(b"sTER\x01"))
    out, done = [data[:8]], False
    for kind, raw in chunks(data):
        if kind == b"IDAT" and not done:
            out.append(ster)
            done = True
        out.append(raw)
    return b"".join(out)


out = sys.argv[1]
os.makedirs(out, exist_ok=True)
for case in sys.argv[2:]:
    name = os.path.basename(case.rstrip("/"))
    for f in sorted(os.listdir(case)):
        if not (f.startswith("pic-") and f.endswith(".png")):
            continue
        im = Image.open(os.path.join(case, f)).convert("RGB")
        if im.width != 3840:
            continue
        bands = {"taskbar": (im.height - 240, im.height)}
        if "kgm" in name or "kg9m" in name:
            bands["topbar"] = (0, 120)
        for band, (y0, y1) in bands.items():
            stem = f"{name}-{f[4:-4]}-{band}"
            pair = im.crop((0, y0, 3840, y1))
            path = os.path.join(out, stem + ".pns")
            with open(path, "wb") as fh:
                fh.write(marked(pair))
            kinds = [k for k, _ in chunks(open(path, "rb").read())]
            assert b"sTER" in kinds and kinds.index(b"sTER") < kinds.index(b"IDAT"), path
            pair.crop((0, 0, 1920, y1 - y0)).save(os.path.join(out, stem + ".png"))
            print(stem, [k.decode() for k in kinds[:4]])
