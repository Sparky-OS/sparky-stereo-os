# SPDX-License-Identifier: MIT
# thumbkeys.py CACHE_DIR...: one line per cached thumbnail (freedesktop thumbnail cache): its source file, size, stereo key,
# generator (from the PNG's tEXt, zTXt and iTXt chunks) and the first 16 hex digits of the SHA-256 of its IDAT data: two caches
# made by different builds hold the same picture when the digits agree.
import glob, hashlib, os, sys, zlib
for d in sys.argv[1:]:
    for p in sorted(glob.glob(os.path.join(d, '*.png'))):
        data = open(p, 'rb').read(); i = 8; keys = {}; idat = hashlib.sha256(); size = ''
        while i < len(data):
            n = int.from_bytes(data[i:i+4], 'big'); t = data[i+4:i+8]; c = data[i+8:i+8+n]
            if t == b'IHDR':
                size = '%dx%d' % (int.from_bytes(c[0:4], 'big'), int.from_bytes(c[4:8], 'big'))
            elif t == b'tEXt':
                k, v = c.split(b'\0', 1); keys[k.decode('latin1')] = v.decode('latin1')
            elif t == b'zTXt':
                k, v = c.split(b'\0', 1); keys[k.decode('latin1')] = zlib.decompress(v[1:]).decode('latin1')
            elif t == b'iTXt':
                k, rest = c.split(b'\0', 1); comp = rest[0]; rest = rest[2:]
                _lang, rest = rest.split(b'\0', 1); _tk, v = rest.split(b'\0', 1)
                keys[k.decode('latin1')] = (zlib.decompress(v) if comp else v).decode('utf-8')
            elif t == b'IDAT':
                idat.update(c)
            i += 12 + n
        uri = keys.get('Thumb::URI', '?').replace('file:///samples/', '')
        print('\t'.join([uri, size, keys.get('X-KDE::Stereo3DLayout', '-') or '-', keys.get('Software', '-'), idat.hexdigest()[:16]]))
