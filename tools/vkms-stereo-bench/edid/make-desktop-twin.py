#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""make-desktop-twin.py IN.bin OUT.bin: a headset EDID that a kernel takes as a desktop display, all else unchanged.

Synthetic, for a rig only, never a device's record. Two marks change, so the kernel's three non-desktop rules all
answer "desktop" (drivers/gpu/drm/drm_edid.c, mainline 368c8aaa):
  - the product code goes up by one, off the internal quirk table (the PnP ID stays);
  - a Microsoft vendor block (OUI ca125c, 21 bytes) becomes version 3 with its desktop-usage bit (payload byte 4,
    bit 6) set, the form Microsoft's specialized-display extension gives a display that may host the desktop.
Each block's checksum is computed again (VESA E-EDID A2, 3.11). Modes, sizes and every other byte stay.
"""
import sys

data = bytearray(open(sys.argv[1], 'rb').read())
if len(data) < 128 or len(data) % 128:
    raise SystemExit('not whole blocks')
product = data[10] | (data[11] << 8)
product += 1
data[10], data[11] = product & 0xFF, product >> 8
changed = 0
for k in range(128, len(data), 128):
    if data[k] != 0x02:
        continue
    d = data[k + 2]
    i = k + 4
    while i < k + d:
        tag, n = data[i] >> 5, data[i] & 0x1F
        p = i + 1
        if tag == 3 and n == 21 and (data[p] | data[p + 1] << 8 | data[p + 2] << 16) == 0xca125c:
            data[p + 3] = 3
            data[p + 4] |= 0x40
            changed += 1
        i += 1 + n
for k in range(0, len(data), 128):
    data[k + 127] = (-sum(data[k:k + 127])) % 256
open(sys.argv[2], 'wb').write(data)
print(f'product 0x{product:04x}, Microsoft blocks changed: {changed}')
