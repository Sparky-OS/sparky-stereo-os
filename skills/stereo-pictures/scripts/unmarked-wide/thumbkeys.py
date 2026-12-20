#!/usr/bin/python3 -I
# thumbkeys.py CACHE_DIR...: one line per thumbnail PNG under each folder (a thumbnail cache, ~/.cache/thumbnails): its size
# folder, the file it belongs to (Thumb::URI's last part), Thumb::MTime, Software (KIO writes "KDE Thumbnail Generator NAME (vN)"
# there, N the plugin's version) and X-KDE::Stereo3DLayout, and the PNG file's own modification time. Run it before and after
# a visit of a folder: a thumbnail made again has a new time, and its Software line says which plugin version made it.
import os, struct, sys, zlib, urllib.parse
def keys(path):
    out = {}
    with open(path, 'rb') as f:
        if f.read(8) != b'\x89PNG\r\n\x1a\n':
            return None
        while True:
            head = f.read(8)
            if len(head) < 8:
                break
            n, kind = struct.unpack('>I4s', head)
            data = f.read(n); f.read(4)
            if kind == b'tEXt':
                k, _, v = data.partition(b'\0'); out[k.decode('latin-1')] = v.decode('latin-1')
            elif kind == b'zTXt':
                k, _, v = data.partition(b'\0'); out[k.decode('latin-1')] = zlib.decompress(v[1:]).decode('latin-1')
            elif kind == b'iTXt':
                k, _, rest = data.partition(b'\0'); comp = rest[0]; rest = rest[2:]
                _, _, rest = rest.partition(b'\0'); _, _, text = rest.partition(b'\0')
                out[k.decode('latin-1')] = (zlib.decompress(text) if comp else text).decode('utf-8')
            elif kind == b'IEND':
                break
    return out
for top in sys.argv[1:]:
    for root, _, files in sorted(os.walk(top)):
        for name in sorted(files):
            p = os.path.join(root, name)
            k = keys(p)
            if k is None:
                continue
            uri = urllib.parse.unquote(k.get('Thumb::URI', '')).rsplit('/', 1)[-1]
            print('\t'.join([os.path.basename(root), uri, k.get('Thumb::MTime', ''), k.get('Software', ''),
                             k.get('X-KDE::Stereo3DLayout', '-') or '-', str(int(os.stat(p).st_mtime))]))
