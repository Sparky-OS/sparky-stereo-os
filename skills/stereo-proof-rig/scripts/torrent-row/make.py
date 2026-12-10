#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Rows 679 and 680: fixtures of our own. row-679.bin (1 MiB from a fixed seed), its single-file row-679.torrent announcing
# only to a tracker on the container's loopback (http://127.0.0.1:6969/announce), the info hash in row-679.btih, and a small
# row-679.html. Usage: make.py OUTDIR
import hashlib, random, sys
from pathlib import Path

def benc(x):
    if isinstance(x, int):
        return b'i%de' % x
    if isinstance(x, (bytes, str)):
        b = x.encode() if isinstance(x, str) else x
        return b'%d:%s' % (len(b), b)
    if isinstance(x, list):
        return b'l' + b''.join(benc(i) for i in x) + b'e'
    if isinstance(x, dict):
        return b'd' + b''.join(benc(k) + benc(x[k]) for k in sorted(x)) + b'e'
    raise TypeError(x)

out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
data = random.Random(679).randbytes(1 << 20)
(out / 'row-679.bin').write_bytes(data)
piece = 1 << 18
pieces = b''.join(hashlib.sha1(data[i:i + piece]).digest() for i in range(0, len(data), piece))
# not private: a magnet link takes the metadata from the seeder (BEP 9); DHT, PeX and LSD are off in the rows and the
# container has no network, so nothing leaves it
info = {'name': 'row-679.bin', 'length': len(data), 'piece length': piece, 'pieces': pieces}
meta = {'announce': 'http://127.0.0.1:6969/announce', 'created by': 'sparky row 679', 'creation date': 1765324800, 'info': info}
(out / 'row-679.torrent').write_bytes(benc(meta))
(out / 'row-679.btih').write_text(hashlib.sha1(benc(info)).hexdigest())
(out / 'row-679.html').write_text('<!DOCTYPE html><html><head><title>Row 679</title></head><body><p>Row 679</p></body></html>\n')
print((out / 'row-679.btih').read_text())
