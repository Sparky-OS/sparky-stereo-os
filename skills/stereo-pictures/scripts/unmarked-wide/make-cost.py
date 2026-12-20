#!/usr/bin/python3 -I
# make-cost.py SETS: the pictures row 1311 times its test on, in SETS/cost: at 3840x1080 and 12000x4000, a real pair
# (lane 473y's bark photograph by Robbie Sproule, CC-BY-2.0, each eye resized), the first guide drawing (resized) and
# the worst case for the search, two halves of independent noise (no block finds a match, so every block searches the
# whole window). Unmarked PNGs.
import os
import sys

import numpy as np
from PIL import Image

sets = sys.argv[1]
out = os.path.join(sets, 'cost')
os.makedirs(out, exist_ok=True)
pair = Image.open(os.path.join(sets, 'pairs', '473y-21-bark-real-photograph-Robbie-Sproule-CC-BY-2.0-side-by-side-3840x1080.png')).convert('RGB')
drawing = Image.open(os.path.join(sets, 'flat', 'guide-drawing-01-workflow-six-steps-white.png')).convert('RGB')
rng = np.random.default_rng(1311)
for w, h in ((3840, 1080), (12000, 4000)):
    half = pair.width // 2
    left = pair.crop((0, 0, half, pair.height)).resize((w // 2, h), Image.Resampling.LANCZOS)
    right = pair.crop((half, 0, 2 * half, pair.height)).resize((w // 2, h), Image.Resampling.LANCZOS)
    im = Image.new('RGB', (w, h))
    im.paste(left, (0, 0))
    im.paste(right, (w // 2, 0))
    im.save(os.path.join(out, f'cost-real-pair-bark-Robbie-Sproule-CC-BY-2.0-{w}x{h}.png'))
    drawing.resize((w, h), Image.Resampling.LANCZOS).save(os.path.join(out, f'cost-guide-drawing-01-{w}x{h}.png'))
    noise = rng.integers(0, 256, size=(h, w, 3), dtype=np.uint8)
    Image.fromarray(noise, 'RGB').save(os.path.join(out, f'cost-independent-noise-{w}x{h}.png'), compress_level=1)
print('cost pictures:', len(os.listdir(out)), 'in', out)
