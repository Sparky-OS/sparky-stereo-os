#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# to-pns.py IN.png OUT.pns: a side by side (full) capture, left eye first, written as PNG with the sTER chunk, mode 1
# (diverging fuse: the left eye's picture on the left; PNG Extensions 1.4.0, 3.6), then read back chunk by chunk.
import struct, sys, zlib
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGB")
w, h = im.size
eye = w // 2
padding = 7 - ((eye - 1) % 8)  # 3.6: the writer pads the left view so the right one starts on a column divisible by 8
if w != 2 * eye + padding:
    sys.exit(f"{src}: width {w} is not two sub-images of {eye} with the padding {padding}")
# Pillow writes no unknown public chunk from PngInfo (sTER's second letter is upper case), so it is spliced in after IHDR
im.save(dst, "PNG")
data = open(dst, "rb").read()
ihdr_end = 8 + 12 + struct.unpack(">I", data[8:12])[0]
ster = struct.pack(">I4s", 1, b"sTER") + b"\x01" + struct.pack(">I", zlib.crc32(b"sTER\x01"))
data = data[:ihdr_end] + ster + data[ihdr_end:]
open(dst, "wb").write(data)
pos, chunks = 8, []
while pos < len(data):
    n, kind = struct.unpack(">I4s", data[pos:pos + 8])
    body = data[pos + 8:pos + 8 + n]
    crc, = struct.unpack(">I", data[pos + 8 + n:pos + 12 + n])
    if zlib.crc32(kind + body) != crc:
        sys.exit(f"{dst}: bad CRC in {kind!r}")
    chunks.append((kind.decode(), body.hex() if kind == b"sTER" else n))
    pos += 12 + n
order = [c[0] for c in chunks]
if "sTER" not in order or order.index("sTER") > order.index("IDAT"):
    sys.exit(f"{dst}: sTER missing or after IDAT: {order}")
print({"file": dst, "size": [w, h], "eye": [eye, h], "sTER": dict(chunks)["sTER"], "chunks": order[:4]})
