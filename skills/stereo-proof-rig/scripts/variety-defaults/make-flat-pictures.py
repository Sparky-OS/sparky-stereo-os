#!/usr/bin/python3
"""make-flat-pictures.py OUT: the pictures of the flat rows (rows-flat.sh, rows-settings.sh), drawn so no file is kept.

  flat-ultrawide-3440x1440.jpg  a flat landscape at 2.39:1, no mark: inside the stereo layer's shape band (2:1 to 3.6:1),
                                its halves not views of one scene (a lake on the left, a sun and a tower on the right)
  unmarked-pair-3840x1080.jpg   an unmarked real pair: one scene drawn twice, nearer things shifted more between the views
  damaged-picture.jpg           a file of text with a picture's name, standing for a damaged photograph
  marked-pair-3840x1080.pns     the same pair as a PNG with its sTER chunk (PNG Extensions 1.4.0, 3.6; mode 1, the left
                                view first), and beside it Variety's sidecar saying "mono": a correction saved into a
                                file Variety had called flat (the file's mark comes first)
  stereo-pair-3840x1080.pns     the same marked pair with no sidecar: a pair Variety sets on a desktop

Muted colours on purpose: the layer's anaglyph detection runs before the shape, and a pair drawn with saturated red on
a blue sky was taken for an anaglyph (each eye a different colouring). Check each with layer-probe.sh before a row.
"""
import io
import random
import struct
import sys
import zlib
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter


def flat_ultrawide():
    rnd = random.Random(677)
    W, H = 3440, 1440
    im = Image.new("RGB", (W, H))
    px = im.load()
    for y in range(H):
        for x in range(W):
            if y < 760:
                t = y / 760
                px[x, y] = (int(70 + 120 * t), int(130 + 80 * t), int(220 - 40 * t))
            else:
                px[x, y] = (40 + (x * 37 + y * 11) % 23, 110 + (x * 13 + y * 7) % 31, 50 + (x * 5) % 17)
    dr = ImageDraw.Draw(im)
    pts = [(0, 900)] + [(x, 760 + int(140 * ((x * 7919) % 997) / 997)) for x in range(0, W + 1, 160)] + [(W, 900), (W, H), (0, H)]
    dr.polygon(pts, fill=(60, 120, 70))
    dr.ellipse((150, 1000, 1300, 1300), fill=(40, 90, 170))
    dr.ellipse((2600, 180, 2900, 480), fill=(255, 230, 120))
    dr.rectangle((3000, 520, 3100, 1100), fill=(120, 100, 90))
    for _ in range(1200):
        x, y = rnd.randrange(W), rnd.randrange(800, H)
        dr.ellipse((x, y, x + 18, y + 26), fill=(30 + rnd.randrange(40), 90 + rnd.randrange(60), 40))
    return im.filter(ImageFilter.GaussianBlur(1.2))


def pair_view(shift):
    r = random.Random(11)
    v = Image.new("RGB", (1920, 1080), (150, 145, 135))
    g = ImageDraw.Draw(v)
    for _ in range(2500):                       # a textured stone wall, far
        x, y, s = r.randrange(-40, 1920), r.randrange(0, 1080), r.randrange(20, 70)
        c = r.randrange(100, 170)
        g.rectangle((x + shift // 8, y, x + shift // 8 + s, y + s // 2), fill=(c, c - 6, c - 14))
    for k in range(18):                         # posts at middle distance
        x = 80 + k * 105
        g.rectangle((x + shift // 2, 200, x + shift // 2 + 30, 1080), fill=(95, 80, 65))
    for k in range(6):                          # near stones
        x, y = 150 + k * 300, 760 + (k % 2) * 90
        g.ellipse((x + shift, y, x + shift + 200, y + 150), fill=(120 + k * 6, 112 + k * 5, 100 + k * 4))
    return v.filter(ImageFilter.GaussianBlur(0.8))


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    flat_ultrawide().save(out / "flat-ultrawide-3440x1440.jpg", quality=92)
    pair = Image.new("RGB", (3840, 1080))
    pair.paste(pair_view(0), (0, 0))
    pair.paste(pair_view(-36), (1920, 0))
    pair.save(out / "unmarked-pair-3840x1080.jpg", quality=92)
    png = io.BytesIO()
    pair.save(png, format="PNG")
    data = png.getvalue()
    body = b"sTER" + b"\x01"
    chunk = struct.pack(">I", 1) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)
    (out / "marked-pair-3840x1080.pns").write_bytes(data[:8 + 25] + chunk + data[8 + 25:])  # after the signature and IHDR
    (out / "marked-pair-3840x1080.pns.metadata.json").write_text('{"stereo": "mono"}\n')
    (out / "stereo-pair-3840x1080.pns").write_bytes(data[:8 + 25] + chunk + data[8 + 25:])  # the same, no sidecar
    (out / "damaged-picture.jpg").write_text("not a picture: this file stands for a damaged photograph in the rows of continuation 5\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
