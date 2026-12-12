#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""nondesktop.py DRM_EDID_C EDID.bin...: what the kernel's EDID parser decides about "non-desktop" for each EDID.

The three rules of drivers/gpu/drm/drm_edid.c (read from the file given, mainline 368c8aaa, v7.4-rc6):
  1. the internal quirk table: EDID_QUIRK('A','B','C', product, BIT(EDID_QUIRK_NON_DESKTOP)) on the PnP ID and product;
  2. a CTA vendor block with Microsoft's OUI ca125c and a payload of exactly 21 bytes (cea_db_is_microsoft_vsdb):
     non-desktop when its version byte is 1 or 2, or 3 with the desktop-usage bit (byte 5, bit 6) clear
     (drm_parse_microsoft_vsdb);
  3. a DisplayID extension of structure version 0x20 whose primary use is 7 (head-mounted VR) or 8 (head-mounted AR)
     (drm_displayid_process_base_section_header).
Also prints what the desktop's depth arithmetic would read: the base block's screen size in cm (bytes 21 and 22) and
the first detailed timing's image size in mm. Input is data: each file is checked for whole blocks and checksums.
"""
import re
import sys


def quirks(source):
    text = open(source, encoding='utf-8').read()
    table = {}
    for m in re.finditer(r"EDID_QUIRK\('(\w)',\s*'(\w)',\s*'(\w)',\s*(0x[0-9a-fA-F]+|\d+),\s*([^)]*\))\)", text):
        if 'EDID_QUIRK_NON_DESKTOP' in m.group(5):
            table[(m.group(1) + m.group(2) + m.group(3), int(m.group(4), 0))] = True
    return table


def pnp(b):
    word = (b[8] << 8) | b[9]
    return ''.join(chr(0x40 + ((word >> s) & 0x1F)) for s in (10, 5, 0)), b[10] | (b[11] << 8)


def cta_blocks(block):
    """Yield (tag, payload) of each data block of one CTA-861 extension."""
    d = block[2]
    i = 4
    while i < d and i < 127:
        tag, n = block[i] >> 5, block[i] & 0x1F
        yield tag, block[i + 1:i + 1 + n]
        i += 1 + n


def analyse(path, table):
    b = open(path, 'rb').read()
    if len(b) < 128 or len(b) % 128:
        return {'file': path, 'error': f'{len(b)} bytes'}
    for k in range(0, len(b), 128):
        if sum(b[k:k + 128]) % 256:
            return {'file': path, 'error': f'block {k // 128} checksum'}
    vendor, product = pnp(b)
    r = {'file': path.rsplit('/', 1)[-1], 'pnp': vendor, 'product': f'0x{product:04x}',
         'quirk': (vendor, product) in table, 'ms_vsdb': None, 'displayid': None,
         'size_cm': (b[21], b[22]), 'dtd_mm': None, 'hdmi_vsdb': False, '3d_present': None}
    d = b[54:72]
    if d[0] | d[1]:
        r['dtd_mm'] = (d[12] | ((d[14] & 0xF0) << 4), d[13] | ((d[14] & 0x0F) << 8))
    for k in range(128, len(b), 128):
        block = b[k:k + 128]
        if block[0] == 0x02:
            for tag, p in cta_blocks(block):
                if tag != 3 or len(p) < 3:
                    continue
                oui = p[0] | (p[1] << 8) | (p[2] << 16)
                if oui == 0xca125c:
                    # the kernel's db[] counts the header byte: db[4] is payload byte 3, db[5] payload byte 4
                    version = p[3] if len(p) > 3 else None
                    usage = bool(p[4] & 0x40) if len(p) > 4 else None
                    r['ms_vsdb'] = {'len': len(p), 'version': version, 'desktop_usage': usage,
                                    'counts': len(p) == 21}
                elif oui == 0x000c03:
                    r['hdmi_vsdb'] = True
                    if len(p) > 7:
                        latency = p[7] & 0xC0
                        idx = 8 + (2 if latency & 0x80 else 0) + (2 if latency & 0x40 else 0)
                        if p[7] & 0x20 and idx < len(p):
                            r['3d_present'] = bool(p[idx] & 0x80)
                        elif len(p) > 7:
                            r['3d_present'] = False
        elif block[0] == 0x70:
            r['displayid'] = {'version': block[1], 'primary_use': block[3]}
    ms = r['ms_vsdb']
    by_vsdb = bool(ms and ms['counts'] and (ms['version'] in (1, 2) or (ms['version'] == 3 and not ms['desktop_usage'])))
    di = r['displayid']
    by_did = bool(di and di['version'] == 0x20 and di['primary_use'] in (7, 8))
    r['by'] = [w for w, v in (('quirk', r['quirk']), ('ms-vsdb', by_vsdb), ('displayid', by_did)) if v]
    r['non_desktop'] = bool(r['by'])
    return r


def main():
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    table = quirks(sys.argv[1])
    print(f'# {len(table)} non-desktop quirk entries read from {sys.argv[1]}')
    print('\t'.join(['file', 'pnp', 'product', 'non_desktop', 'by', 'ms_vsdb', 'displayid', 'size_cm', 'dtd_mm',
                     'hdmi_vsdb', '3d_present']))
    for path in sys.argv[2:]:
        r = analyse(path, table)
        if 'error' in r:
            print(f"{r['file']}\tERROR {r['error']}")
            continue
        ms = r['ms_vsdb']
        ms_text = f"v{ms['version']} len{ms['len']} usage={int(bool(ms['desktop_usage']))}" if ms else '-'
        di = r['displayid']
        di_text = f"v0x{di['version']:02x} use{di['primary_use']}" if di else '-'
        print('\t'.join([r['file'], r['pnp'], r['product'], 'yes' if r['non_desktop'] else 'no', '+'.join(r['by']) or '-',
                         ms_text, di_text, '%dx%d' % r['size_cm'], '%dx%d' % r['dtd_mm'] if r['dtd_mm'] else '-',
                         'yes' if r['hdmi_vsdb'] else 'no', str(r['3d_present'])]))


if __name__ == '__main__':
    main()
