#!/usr/bin/env python3
"""mkfix.py OUTDIR: the fixtures. Each eye is labelled: the left eye red (200,30,30) with "LEFT", the right eye
blue (30,30,200) with "RIGHT", a white ring shifted +8 px in the left eye and -8 px in the right (the same labels as the
viewers' fixtures).
PNG marks are written by this script alone: one sTER chunk right after IHDR, its CRC by zlib (PNG Extensions 1.4.0,
3.6; PNG 3rd edition 5.3, 5.5); no Qt and no stereo layer write any fixture."""
import io, os, struct, sys, zlib
from PIL import Image, ImageDraw, ImageFont

out = sys.argv[1]
os.makedirs(out, exist_ok=True)


def eye(color, text, shift, size=(640, 480)):
    im = Image.new('RGB', size, color)
    d = ImageDraw.Draw(im)
    d.text((40, 40), text, fill='white', font=ImageFont.load_default(size=64))
    cx, cy = size[0] // 2, size[1] // 2 + 20
    d.ellipse((cx - 90 + shift, cy - 90, cx + 90 + shift, cy + 90), outline='white', width=8)
    return im


def side(a, b):
    im = Image.new('RGB', (a.width + b.width, a.height))
    im.paste(a, (0, 0))
    im.paste(b, (a.width, 0))
    return im


def stacked(a, b):
    im = Image.new('RGB', (a.width, a.height + b.height))
    im.paste(a, (0, 0))
    im.paste(b, (0, a.height))
    return im


def png_bytes(im, ster=None):
    buf = io.BytesIO()
    im.save(buf, 'PNG')
    data = buf.getvalue()
    if ster is None:
        return data
    body = b'sTER' + bytes([ster])
    chunk = struct.pack('>I', 1) + body + struct.pack('>I', zlib.crc32(body) & 0xffffffff)
    return data[:33] + chunk + data[33:]  # signature (8) + IHDR (25)


L, R = eye((200, 30, 30), 'LEFT', 8), eye((30, 30, 200), 'RIGHT', -8)
Ls, Rs = eye((200, 30, 30), 'LEFT', 8, (500, 400)), eye((30, 30, 200), 'RIGHT', -8, (500, 400))
files = {
    # W1: unmarked JPEG, top and bottom, left eye on top (a common case): no shape rule, flat until a packing is chosen
    'w1-tb.jpg': ('jpeg', stacked(L, R), None),
    # W1: unmarked JPEG, side by side with the right eye first: a pair by its shape, the eyes the wrong way round
    'w1-sbs-rl.jpg': ('jpeg', side(R, L), None),
    # W2: sTER mode 1 (left eye on the left) on pixels that hold the right eye on the left: the mark is wrong
    'w2-swap.pns': ('png', side(R, L), 1),
    # W2: unmarked side by side PNG, left eye first, 1280 wide (divisible by 16)
    'w2-plain.png': ('png', side(L, R), None),
    # W2 refusals: 1000 wide (padding would be 8: the register's decoder rejects it), top and bottom, Not 3D on a pair
    'w2-width.png': ('png', side(Ls, Rs), None),
    'w2-tb.png': ('png', stacked(L, R), None),
    'w2-flat.pns': ('png', side(L, R), 1),
    # the 2D control
    'flat-2d.png': ('png', eye((60, 140, 60), 'FLAT', 0), None),
}
for name, (kind, im, ster) in files.items():
    path = os.path.join(out, name)
    if kind == 'jpeg':
        im.save(path, 'JPEG', quality=95)
    else:
        open(path, 'wb').write(png_bytes(im, ster))
    print(name, im.size, 'sTER=%s' % ster)
