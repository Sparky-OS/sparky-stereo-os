#!/usr/bin/python3 -I
# strip-marks.py OUTDIR FILE...: copies of marked stereo pictures with their marks taken out, for the set of real pairs that
# must stay pairs (row 1311). A PNG loses its sTER chunk (PNG Extensions 1.4.0, section 3.6) and is named .png; a JPEG loses
# its _JPSJPS_ APP3 block and is named .jpg, because the .pns and .jps names are marks too (shared-mime-info's globs).
# Every other byte is kept. Each copy is checked afterwards: no sTER, no _JPSJPS_, and the same pixels as the source
# (Pillow decodes both). Prints one line per file and a last line with the count.
import os
import struct
import sys
import zlib

from PIL import Image

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
done = 0


def png_without_ster(data):
    assert data[:8] == b'\x89PNG\r\n\x1a\n'
    i, kept, dropped = 8, [data[:8]], 0
    while i < len(data):
        n, = struct.unpack('>I', data[i:i + 4])
        t = data[i + 4:i + 8]
        whole = data[i:i + 12 + n]
        assert zlib.crc32(data[i + 4:i + 8 + n]) & 0xffffffff == struct.unpack('>I', data[i + 8 + n:i + 12 + n])[0]
        if t == b'sTER':
            dropped += 1
        else:
            kept.append(whole)
        i += 12 + n
    return b''.join(kept), dropped


def jpeg_without_jps(data):
    assert data[:2] == b'\xff\xd8'
    i, kept, dropped = 2, [data[:2]], 0
    while True:
        assert data[i] == 0xFF
        m = data[i + 1]
        if m == 0xDA:
            kept.append(data[i:])
            break
        n, = struct.unpack('>H', data[i + 2:i + 4])
        seg = data[i:i + 2 + n]
        if m == 0xE3 and seg[4:12] == b'_JPSJPS_':
            dropped += 1
        else:
            kept.append(seg)
        i += 2 + n
    return b''.join(kept), dropped


for src in sys.argv[2:]:
    data = open(src, 'rb').read()
    base = src.rstrip('/').split('/')
    name = '-'.join(p for p in base[-4:] if p not in ('contents', 'stereo', 'pictures', 'demo', 'share', 'usr'))
    stem, ext = os.path.splitext(name)
    if data[:4] == b'\x89PNG':
        new, dropped = png_without_ster(data)
        dst = os.path.join(out, stem + '-mark-stripped.png')
        mark = 'sTER'
    else:
        new, dropped = jpeg_without_jps(data)
        dst = os.path.join(out, stem + '-mark-stripped.jpg')
        mark = '_JPSJPS_'
    open(dst, 'wb').write(new)
    a, b = Image.open(src), Image.open(dst)
    same = a.size == b.size and a.tobytes() == b.tobytes()
    left = (b'sTER' in new[:4096] and data[:4] == b'\x89PNG') or b'_JPSJPS_' in new
    print('%s -> %s: %d %s removed, %dx%d, pixels %s, mark left %s' % (src, os.path.basename(dst), dropped, mark, b.size[0],
          b.size[1], 'equal' if same else 'DIFFER', 'yes' if left else 'no'))
    if same and not left:
        done += 1
print('copies without marks: %d of %d' % (done, len(sys.argv) - 2))
sys.exit(0 if done == len(sys.argv) - 2 else 1)
