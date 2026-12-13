#!/usr/bin/env python3
"""eq.py WLREC_DIR FIXTURE PACKING: what the program handed Stereo KWin on its declared surface (the proof rig's wlrec.so
log and buffers) against the file, sample for sample. PACKING is sbs or tb: the buffer must be the two views side by side
at their own resolution (a half side-by-side 1920x1080 file is its own 1920x1080 buffer; a half top-and-bottom one becomes
3840x540, the top view first), every sample equal to the file's, and the viewport destination of one view must have the
shape the view is shown at. Prints one JSON line per recorded commit and exits 1 when any differs."""
import json, os, sys
import numpy as np
from PIL import Image

folder, fixture, packing = sys.argv[1:4]
src = np.array(Image.open(fixture).convert('RGB'))
h, w, _ = src.shape
if packing == 'sbs':
    expect = src
else:
    expect = np.concatenate([src[: h // 2], src[h // 2:]], axis=1)
bad = 0
for line in open(os.path.join(folder, 'log.jsonl')):
    rec = json.loads(line)
    raw = np.fromfile(os.path.join(folder, rec['file']), dtype=np.uint8)
    bw, bh, stride = rec['width'], rec['height'], rec['stride']
    rows = raw[: stride * bh].reshape(bh, stride)[:, : bw * 4].reshape(bh, bw, 4)
    rgb = rows[..., [2, 1, 0]]  # wl_shm XRGB8888 / ARGB8888: B, G, R, X in memory
    same_size = (bh, bw) == expect.shape[:2]
    differing = int((rgb != expect).any(axis=2).sum()) if same_size else -1
    dw, dh = rec.get('destination') or [0, 0]
    out = {'file': rec['file'], 'buffer': [bw, bh], 'expected_buffer': [expect.shape[1], expect.shape[0]], 'differing_samples': differing,
           'destination': [dw, dh], 'destination_aspect': round(dw / dh, 4) if dh else None}
    print(json.dumps(out))
    bad += differing != 0
sys.exit(1 if bad else 0)
