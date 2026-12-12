#!/usr/bin/env python3
"""filestate.py FILE [STATE_DIR]: the file as the person has it, as one JSON line: SHA-256, size, modification and change
times, extended attributes, and its stereo marks read by this parser alone (no Qt, no stereo layer):
- PNG: every chunk in order, each CRC checked (PNG 3rd edition, 5.3 and 5.5), the sTER modes (PNG Extensions 1.4.0, 3.6)
  and the register's decoder split for the width (padding = 15 - ((W - 1) mod 16), subimage = (W - padding) / 2);
- JPEG: the JPS descriptor of an APP3 _JPSJPS_ segment (VRex 1997) and whether an MPF APP2 is present.
With STATE_DIR, the shared per-file store's entries ($XDG_STATE_HOME/stereo-policy/files) are listed with their text.
Exits 1 when a PNG chunk's CRC is wrong or its structure is broken."""
import hashlib, json, os, struct, sys, zlib


def png(data):
    out = {'chunks': [], 'ster': [], 'crc_ok': True}
    if data[:8] != b'\x89PNG\r\n\x1a\n':
        return None
    i = 8
    while i < len(data):
        if len(data) - i < 12:
            out['broken'] = 'short chunk header at %d' % i
            return out
        n = struct.unpack('>I', data[i:i + 4])[0]
        t = data[i + 4:i + 8]
        body = data[i + 8:i + 8 + n]
        crc = struct.unpack('>I', data[i + 8 + n:i + 12 + n])[0]
        if zlib.crc32(t + body) & 0xffffffff != crc:
            out['crc_ok'] = False
        out['chunks'].append(t.decode('latin-1'))
        if t == b'IHDR':
            out['width'], out['height'] = struct.unpack('>II', body[:8])
        if t == b'sTER':
            out['ster'].append(body[0] if len(body) == 1 else 'length %d' % len(body))
        i += 12 + n
        if t == b'IEND':
            out['after_iend'] = len(data) - i
            break
    w = out.get('width', 0)
    if w:
        padding = 15 - ((w - 1) % 16)
        out['ster_split'] = None if padding > 7 else {'padding': padding, 'subimage': (w - padding) // 2}
    if out['ster']:
        first_idat = out['chunks'].index('IDAT') if 'IDAT' in out['chunks'] else -1
        out['ster_before_idat'] = out['chunks'].index('sTER') < first_idat
    return out


def jpeg(data):
    if data[:2] != b'\xff\xd8':
        return None
    out = {'jps': None, 'mpf': False}
    i = 2
    while i + 4 <= len(data) and data[i] == 0xff:
        while i < len(data) and data[i] == 0xff and data[i + 1] == 0xff:
            i += 1
        m = data[i + 1]
        n = struct.unpack('>H', data[i + 2:i + 4])[0]
        if m == 0xe3 and data[i + 4:i + 12] == b'_JPSJPS_':
            desc = struct.unpack('>I', data[i + 14:i + 18])[0]
            out['jps'] = {'value': '%08x' % desc, 'type': desc & 255, 'layout': (desc >> 8) & 255,
                          'left_first': bool(desc >> 18 & 1), 'half_w': bool(desc >> 17 & 1), 'half_h': bool(desc >> 16 & 1)}
        if m == 0xe2 and data[i + 4:i + 8] == b'MPF\0':
            out['mpf'] = True
        if m == 0xda:
            break
        i += 2 + n
    return out


def main():
    path = sys.argv[1]
    data = open(path, 'rb').read()
    st = os.stat(path)
    attrs = {}
    for name in os.listxattr(path):
        attrs[name] = os.getxattr(path, name).hex()
    res = {'file': os.path.basename(path), 'sha256': hashlib.sha256(data).hexdigest(), 'size': len(data),
           'mtime_ns': st.st_mtime_ns, 'ctime_ns': st.st_ctime_ns, 'inode': st.st_ino, 'xattrs': attrs}
    p = png(data)
    if p is not None:
        res['png'] = p
    j = jpeg(data)
    if j is not None:
        res['jpeg'] = j
    if len(sys.argv) > 2:
        store = os.path.join(sys.argv[2], 'stereo-policy', 'files')
        entries = {}
        if os.path.isdir(store):
            for name in sorted(os.listdir(store)):
                full = os.path.join(store, name)
                if os.path.isfile(full):
                    entries[name] = open(full, encoding='utf-8', errors='replace').read()
        res['store'] = entries
    print(json.dumps(res, sort_keys=True))
    if p is not None and (not p['crc_ok'] or 'broken' in p):
        sys.exit(1)


main()
