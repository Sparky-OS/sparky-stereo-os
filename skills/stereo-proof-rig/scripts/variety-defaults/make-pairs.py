#!/usr/bin/env python3
"""make-pairs.py OUT W H: the stereo row's pictures, each eye W x H (the screen's size), told apart by colour.

The left eye has a red bar at x = 0.45 W, the right eye a green bar 80 px further right, on grey:
  pair.jps  JPEG, right eye first (the JPS order, which Variety reads from the extension)
  pair.pns  PNG, left eye first, marked so by its sTER chunk, mode 1 (PNG Extensions 1.4.0, 3.6)
  flat.jpg  the 2D control: one picture with a blue bar at 0.45 W
  pair-tb.jpg  JPEG, left eye on top, with no mark of its own: its layout only in Variety's sidecar word
               (pair-tb.jpg.metadata.json, "topBottomLeftFirst")
  pair.mpo  MPO, the left eye the first image (CIPA DC-007)
"""
import os, struct, sys, zlib
from PIL import Image, ImageDraw

out, W, H = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
os.makedirs(out, exist_ok=True)
X, D, B = int(W * 0.45), 80, 40


def eye(colour, x):
    im = Image.new("RGB", (W, H), (128, 128, 128))
    ImageDraw.Draw(im).rectangle([x, 0, x + B - 1, H - 1], fill=colour)
    return im


left, right = eye((220, 30, 30), X), eye((30, 200, 30), X + D)


def pair(first, second):
    im = Image.new("RGB", (2 * W, H))
    im.paste(first, (0, 0))
    im.paste(second, (W, 0))
    return im


pair(right, left).save(os.path.join(out, "pair.jps"), "JPEG", quality=95)
png = os.path.join(out, "pair.png")
pair(left, right).save(png, "PNG")
data = open(png, "rb").read()
os.remove(png)
assert (2 * W) % 16 == 0, "sTER needs a width divisible by 16 (3.6)"
i = data.index(b"IDAT") - 4  # the sTER chunk goes before the first IDAT
body = b"\x01"
ster = struct.pack(">I", 1) + b"sTER" + body + struct.pack(">I", zlib.crc32(b"sTER" + body))
open(os.path.join(out, "pair.pns"), "wb").write(data[:i] + ster + data[i:])
eye((30, 30, 220), X).save(os.path.join(out, "flat.jpg"), "JPEG", quality=95)
tb = Image.new("RGB", (W, 2 * H))
tb.paste(left, (0, 0))
tb.paste(right, (0, H))
tb.save(os.path.join(out, "pair-tb.jpg"), "JPEG", quality=95)
open(os.path.join(out, "pair-tb.jpg.metadata.json"), "w").write('{"stereo": "topBottomLeftFirst"}')
mpo = os.path.join(out, "pair.mpo")
left.save(mpo, "MPO", save_all=True, append_images=[right], quality=95)
# Pillow types the two images "Baseline MP Primary Image" and "Undefined"; a stereo pair is two "Multi-Frame Image:
# Disparity" images (CIPA DC-007, 5.2.3.3.1, MP Type 0x020002), which is what a reader takes as a pair
data = bytearray(open(mpo, "rb").read())
t = data.index(b"MPF\x00") + 4
order = "<" if data[t:t + 2] == b"II" else ">"
ifd = t + struct.unpack(order + "I", data[t + 4:t + 8])[0]
for i in range(struct.unpack(order + "H", data[ifd:ifd + 2])[0]):
    tag, kind, count, value = struct.unpack(order + "HHII", data[ifd + 2 + 12 * i:ifd + 14 + 12 * i])
    if tag == 0xB002:
        for n in range(count // 16):
            at = t + value + 16 * n
            data[at:at + 4] = struct.pack(order + "I", 0x020002)
open(mpo, "wb").write(bytes(data))
print("left eye red at %d..%d, right eye green at %d..%d, flat blue at %d..%d (eye %dx%d)" % (X, X + B - 1, X + D, X + D + B - 1, X, X + B - 1, W, H))
