#!/usr/bin/env python3
"""mkfix.py OUT: the fixtures of row 747, each eye labelled by its colour (the left eye red, the right eye blue) and
holding one black disc that is round only when the eye is shown at its right shape, over a fine noise that any resampling
of an eye would change (so the buffer handed over can be compared with the file sample for sample).

  half-sbs.png       1920x1080, no mark: two 960x1080 eyes squeezed to half their width (a 3D television's or a game's
                     capture); the disc is 300 wide and 600 high in each eye's samples, round at 16:9
  half-tb.png        1920x1080, no mark: two 1920x540 eyes squeezed to half their height; the disc 600 wide, 300 high
  square-sbs.png     2160x1080, no mark: two full 1080x1080 eyes (two square photos); the disc 600 by 600
  marked-half-sbs.pns  half-sbs.png's pixels with PNG's sTER chunk, mode 1 (PNG Extensions 1.4.0, 3.6): a marked file
  half-sbs-halfflag.jps, half-sbs-noflag.jps  the half pair as JPS, the descriptor saying side by side, left eye first, with
                     and without its half width flag: marked files
The right eye's disc sits 12 shown pixels to the left of the left eye's (6 samples of a half width view), a little in front
of the screen, so each eye is told from the other by its colour and its place."""
import os, struct, sys, zlib
import numpy as np
from PIL import Image

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
rng = np.random.default_rng(747)


def eye(width, height, colour, disc_w, disc_h, dx):
    noise = rng.integers(-10, 11, size=(height, width, 1))
    base = np.array(colour, dtype=np.int32)[None, None, :] + noise
    yy, xx = np.mgrid[0:height, 0:width]
    cx, cy = width / 2 + dx, height / 2
    inside = ((xx + 0.5 - cx) / (disc_w / 2)) ** 2 + ((yy + 0.5 - cy) / (disc_h / 2)) ** 2 <= 1
    base[inside] = np.array([8, 8, 8]) + noise[inside] // 4
    return np.clip(base, 0, 255).astype(np.uint8)


RED, BLUE = (200, 40, 40), (40, 40, 200)


def save(name, pixels):
    Image.fromarray(pixels).save(os.path.join(out, name), optimize=False)
    print(name, pixels.shape[1], 'x', pixels.shape[0])


# half side by side: each eye 960x1080, shown 1920x1080 (the frame's shape): a disc of 600 shown is 300 samples wide
half_sbs = np.concatenate([eye(960, 1080, RED, 300, 600, 0), eye(960, 1080, BLUE, 300, 600, -6)], axis=1)
save('half-sbs.png', half_sbs)
# half top and bottom: each eye 1920x540, shown 1920x1080: the disc 600 wide, 300 samples high
half_tb = np.concatenate([eye(1920, 540, RED, 600, 300, 0), eye(1920, 540, BLUE, 600, 300, -12)], axis=0)
save('half-tb.png', half_tb)
# full side by side of two square photos: each eye 1080x1080 shown as it is
square = np.concatenate([eye(1080, 1080, RED, 600, 600, 0), eye(1080, 1080, BLUE, 600, 600, -12)], axis=1)
save('square-sbs.png', square)


def chunk(kind, data):
    return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)


# the same half pair marked: sTER mode 1 right after IHDR (1920 is divisible by 16, so the decoder's split is the halves)
raw = open(os.path.join(out, 'half-sbs.png'), 'rb').read()
ihdr_end = 8 + 12 + struct.unpack('>I', raw[8:12])[0]
marked = raw[:ihdr_end] + chunk(b'sTER', b'\x01') + raw[ihdr_end:]
open(os.path.join(out, 'marked-half-sbs.pns'), 'wb').write(marked)
print('marked-half-sbs.pns sTER 1')
# the half pair as JPS, its descriptor (the VRex _JPSJPS_ block in APP3, as stereo-jpeg.c reads it) saying side by side,
# left eye first (type 1, layout 2, flag 4), once with the half width flag (2) and once without: two marked files
jpeg = os.path.join(out, 'half-sbs.jpg')
Image.fromarray(half_sbs).save(jpeg, quality=100, subsampling=0)
plain = open(jpeg, 'rb').read()
os.remove(jpeg)
for name, flags in (('half-sbs-halfflag.jps', 0x06), ('half-sbs-noflag.jps', 0x04)):
    value = 1 | 2 << 8 | flags << 16
    payload = b'_JPSJPS_' + struct.pack('>HIH', 4, value, 0)
    segment = b'\xff\xe3' + struct.pack('>H', 2 + len(payload)) + payload
    open(os.path.join(out, name), 'wb').write(plain[:2] + segment + plain[2:])
    print(name, 'descriptor %08x' % value)
