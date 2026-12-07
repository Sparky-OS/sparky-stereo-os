#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# ogg-drop-first.py IN OUT N: writes IN (one logical Ogg stream whose packets each fit in one segment run) to OUT
# without its packet number N (counted from 0, headers included), each page's CRC recomputed (Ogg's CRC-32, polynomial
# 0x04C11DB7, no reflection, RFC 3533 section 6). For telling whether the loss of one packet alone gives a decoder's
# fault (row 642, continuation 15: VLC's Ogg demuxer drops the first Speex audio packet).
import struct
import sys


def crc_table():
    t = []
    for i in range(256):
        r = i << 24
        for _ in range(8):
            r = ((r << 1) ^ 0x04C11DB7) & 0xFFFFFFFF if r & 0x80000000 else (r << 1) & 0xFFFFFFFF
        t.append(r)
    return t


TABLE = crc_table()


def crc(data):
    r = 0
    for b in data:
        r = ((r << 8) & 0xFFFFFFFF) ^ TABLE[((r >> 24) ^ b) & 0xFF]
    return r


def main():
    src, dst, drop = sys.argv[1], sys.argv[2], int(sys.argv[3])
    d = open(src, "rb").read()
    pos, n, out = 0, 0, bytearray()
    while pos < len(d):
        if d[pos:pos + 4] != b"OggS":
            raise SystemExit(f"no page at byte {pos}")
        head = bytearray(d[pos:pos + 27])
        nseg = d[pos + 26]
        segs = list(d[pos + 27:pos + 27 + nseg])
        p = pos + 27 + nseg
        body, new_segs, run, run_segs = bytearray(), [], bytearray(), []
        for s in segs:
            run += d[p:p + s]
            run_segs.append(s)
            p += s
            if s < 255:
                if n != drop:
                    body += run
                    new_segs += run_segs
                n += 1
                run, run_segs = bytearray(), []
        if run_segs:
            raise SystemExit("a packet continues on the next page: not handled")
        pos = p
        head[26] = len(new_segs)
        page = head + bytes(new_segs) + body
        page[22:26] = b"\0\0\0\0"
        page[22:26] = struct.pack("<I", crc(page))
        out += page
    open(dst, "wb").write(out)


if __name__ == "__main__":
    main()
