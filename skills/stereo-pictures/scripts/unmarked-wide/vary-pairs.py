#!/usr/bin/python3 -I
# vary-pairs.py SETS_DIR: more real pairs for row 1311's first set, made from pairs already rendered by two cameras
# (render-pairs.py) and from a real photograph of lane 473y, by changing one eye the way real rigs and hand-held pairs
# differ: one eye turned by 1.5 and 3 degrees, one eye zoomed 2 %, a colour cast on one eye (white balance), the eyes in
# the other order (cross-eyed), heavy noise of its own in each eye, a strong JPEG. Writes SETS_DIR/var/ and prints one
# line per file. Every output keeps the 2:1 to 3.6:1 shape and carries no mark.
import os
import sys

import numpy as np
from PIL import Image

sets = sys.argv[1]
out = os.path.join(sets, 'var')
os.makedirs(out, exist_ok=True)


def halves(path):
    im = Image.open(path).convert('RGB')
    w, h = im.size
    return im.crop((0, 0, w // 2, h)), im.crop((w // 2, 0, 2 * (w // 2), h))


def join(left, right):
    w, h = left.size
    im = Image.new('RGB', (2 * w, h))
    im.paste(left, (0, 0))
    im.paste(right, (w, 0))
    return im


def turned(eye, degrees):
    return eye.rotate(degrees, resample=Image.Resampling.BICUBIC, expand=False, fillcolor=(0, 0, 0))


def zoomed(eye, factor):
    w, h = eye.size
    big = eye.resize((round(w * factor), round(h * factor)), Image.Resampling.BICUBIC)
    x, y = (big.size[0] - w) // 2, (big.size[1] - h) // 2
    return big.crop((x, y, x + w, y + h))


def cast(eye, gains):
    a = np.asarray(eye).astype(np.float64) * np.array(gains)[None, None, :]
    return Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8))


def noisy(eye, sd, seed):
    rng = np.random.default_rng(seed)
    a = np.asarray(eye).astype(np.float64) + rng.normal(0, sd, (eye.size[1], eye.size[0], 1))
    return Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8))


pov = os.path.join(sets, 'pov')
city = os.path.join(pov, 'pov-city-facades-windows-3840x1080.png')
garden = os.path.join(pov, 'pov-jpeg-garden-q70-3200x1200.jpg')
spheres = os.path.join(pov, 'pov-glossy-spheres-checker-2880x1080.png')
books = os.path.join(pov, 'pov-bookshelf-repeating-books-2880x1080.png')
photo = os.path.join(sets, 'pairs', '473y-21-bark-real-photograph-Robbie-Sproule-CC-BY-2.0-side-by-side-3840x1080.png')
made = []
for src, tag in ((city, 'city'), (spheres, 'spheres')):
    L, R = halves(src)
    w, h = L.size
    made.append((f'var-{tag}-right-eye-turned-1.5deg-{2 * w}x{h}.png', join(L, turned(R, 1.5))))
    made.append((f'var-{tag}-right-eye-turned-3deg-{2 * w}x{h}.png', join(L, turned(R, 3.0))))
    made.append((f'var-{tag}-right-eye-zoomed-2pc-{2 * w}x{h}.png', join(L, zoomed(R, 1.02))))
    made.append((f'var-{tag}-right-eye-colour-cast-{2 * w}x{h}.png', join(L, cast(R, (1.15, 1.0, 0.8)))))
    made.append((f'var-{tag}-cross-eyed-order-{2 * w}x{h}.png', join(R, L)))
    made.append((f'var-{tag}-heavy-noise-each-eye-{2 * w}x{h}.png', join(noisy(L, 25, 1), noisy(R, 25, 2))))
L, R = halves(books)
w, h = L.size
made.append((f'var-books-strong-jpeg-q40-{2 * w}x{h}.jpg', join(L, R)))
L, R = halves(garden)
w, h = L.size
made.append((f'var-garden-right-eye-turned-2deg-zoomed-1pc-{2 * w}x{h}.png', join(L, zoomed(turned(R, 2.0), 1.01))))
L, R = halves(photo)
w, h = L.size
made.append((f'var-473y-21-bark-Robbie-Sproule-CC-BY-2.0-cross-eyed-order-{2 * w}x{h}.png', join(R, L)))
for name, im in made:
    W, H = im.size
    assert 2 * H <= W <= 3.6 * H, name
    path = os.path.join(out, name)
    if name.endswith('.jpg'):
        im.save(path, quality=40)
    else:
        im.save(path)
    print(name)
print(f'made {len(made)} pairs in {out}')
