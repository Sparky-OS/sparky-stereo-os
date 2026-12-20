#!/usr/bin/python3 -I
# make-redcyan.py SETS [RED_CYAN_COPIES] (row 1311, part of row 1314): the red-cyan pictures the colour test must keep
# finding, in SETS/redcyan: the red-cyan copies of a folder of real pairs as they are (RED_CYAN_COPIES, read only: every file
# with "red-cyan" in its name, named 473y-NAME as lane 473y's were), and pictures made here from real
# pairs of row 1311's sets at the sizes people keep, wide ones (inside the shape band of a pair, 2:1 to 3.6:1) included:
# colour (red from the left eye, green and blue from the right), half colour (the left eye's brightness in red), grey
# (both eyes' brightness) and Eric Dubois' least-squares matrices for red-cyan glasses. Unmarked PNGs and JPEGs.
import os
import shutil
import sys

import numpy as np
from PIL import Image

sets = sys.argv[1]
out = os.path.join(sets, 'redcyan')
os.makedirs(out, exist_ok=True)
copies = sys.argv[2] if len(sys.argv) > 2 else None
for name in sorted(os.listdir(copies)) if copies else []:
    if 'red-cyan' in name:
        shutil.copyfile(os.path.join(copies, name), os.path.join(out, '473y-' + name))

DUBOIS_L = np.array([[0.437, 0.449, 0.164], [-0.062, -0.062, -0.024], [-0.048, -0.050, -0.017]])
DUBOIS_R = np.array([[-0.011, -0.032, -0.007], [0.377, 0.761, 0.009], [-0.026, -0.093, 1.234]])


def eyes(path):
    im = Image.open(path).convert('RGB')
    half = im.width // 2
    return im.crop((0, 0, half, im.height)), im.crop((half, 0, 2 * half, im.height))


def anaglyph(left, right, kind):
    l = np.asarray(left, dtype=np.float64)
    r = np.asarray(right, dtype=np.float64)
    luma = lambda a: a @ np.array([0.299, 0.587, 0.114])
    out = np.empty_like(l)
    if kind == 'colour':
        out[..., 0], out[..., 1], out[..., 2] = l[..., 0], r[..., 1], r[..., 2]
    elif kind == 'half-colour':
        out[..., 0], out[..., 1], out[..., 2] = luma(l), r[..., 1], r[..., 2]
    elif kind == 'grey':
        out[..., 0], out[..., 1], out[..., 2] = luma(l), luma(r), luma(r)
    else:
        out = l @ DUBOIS_L.T + r @ DUBOIS_R.T
    return Image.fromarray(np.clip(np.rint(out), 0, 255).astype(np.uint8), 'RGB')


def crop(im, ratio):
    # the middle band of the eye at that shape (width over height)
    h = round(im.width / ratio)
    if h <= im.height:
        top = (im.height - h) // 2
        return im.crop((0, top, im.width, top + h))
    w = round(im.height * ratio)
    left = (im.width - w) // 2
    return im.crop((left, 0, left + w, im.height))


made = [
    # (source pair, kind, shape or None for the eye as it is, width people keep, format)
    ('pairs/SparkyStereoMarbleAtlantic-7680x2160-mark-stripped.png', 'colour', 2.4, 1920, 'png'),
    ('pairs/SparkyStereoDoubleHelix-7680x2160-mark-stripped.png', 'dubois', 3.0, 2400, 'png'),
    ('pairs/SparkyStereoKubrickLight-7680x2160-mark-stripped.png', 'half-colour', 3.5, 3500, 'jpg'),
    ('pairs/SparkyStereoAvogadroCaffeine-7680x2160-mark-stripped.png', 'grey', 2.0, 2000, 'png'),
    ('pairs/SparkyStereoOrbits-7680x2160-mark-stripped.png', 'colour', 2.39, 2560, 'jpg'),
    ('pov/pov-city-facades-windows-3840x1080.png', 'colour', 2.4, 1920, 'png'),
    ('pov/pov-repeating-tiles-bathroom-3200x1000.png', 'dubois', 2.4, 1600, 'png'),
    ('pov/pov-bookshelf-repeating-books-2880x1080.png', 'half-colour', 2.2, 1440, 'jpg'),
    ('pairs/473y-21-bark-real-photograph-Robbie-Sproule-CC-BY-2.0-side-by-side-3840x1080.png', 'colour', 2.4, 1920, 'png'),
    ('pairs/473y-42-wood-panel-3D-wood-sunk-icons-at-the-panel-side-by-side-3840x1080.png', 'dubois', 3.0, 1920, 'png'),
    ('pov/pov-night-street-lamps-3840x1080.png', 'colour', None, 1920, 'jpg'),
    ('pov/pov-glossy-spheres-checker-2880x1080.png', 'dubois', None, 1440, 'png'),
    ('pairs/SparkyStereoMeridians-7680x2160-mark-stripped.png', 'half-colour', None, 1920, 'png'),
    ('pov/pov-grass-fine-texture-2880x1080.png', 'grey', None, 1024, 'jpg'),
    ('pairs/sView-demo_robot-mark-stripped.jpg', 'colour', None, None, 'jpg'),
    ('pov/pov-text-sign-in-scene-3200x900.png', 'dubois', 4 / 3, 1200, 'png'),
]
for source, kind, ratio, width, fmt in made:
    left, right = eyes(os.path.join(sets, source))
    if ratio:
        left, right = crop(left, ratio), crop(right, ratio)
    if width and width != left.width:
        size = (width, round(left.height * width / left.width))
        left = left.resize(size, Image.Resampling.LANCZOS)
        right = right.resize(size, Image.Resampling.LANCZOS)
    im = anaglyph(left, right, kind)
    base = os.path.splitext(os.path.basename(source))[0]
    base = base.replace('-mark-stripped', '').replace('-side-by-side', '')
    name = f'made-{kind}-{base}-{im.width}x{im.height}.{fmt}'
    if fmt == 'jpg':
        im.save(os.path.join(out, name), quality=90)
    else:
        im.save(os.path.join(out, name))
for name in sorted(os.listdir(out)):
    with Image.open(os.path.join(out, name)) as im:
        print(f'{name}\t{im.width}x{im.height}\t{im.width / im.height:.3f}')
