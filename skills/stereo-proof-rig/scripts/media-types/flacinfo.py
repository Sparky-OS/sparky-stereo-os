#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# flacinfo.py FILE...: for a native FLAC file or an Ogg FLAC file, the STREAMINFO (minimum and maximum block size, total
# samples), every frame found (native: a sync code whose header CRC-8 and frame CRC-16 hold, RFC 9639 9.1 and 9.3; Ogg:
# one frame a packet after the header packets, RFC 9639 10.1), the sum of the frames' block sizes, and the last frame's
# block size with how it is coded: "standard" (a block size code 1 to 5 or 8 to 15) or "explicit" (code 6 or 7, the
# size in the header's uncommon block size bytes). "short_standard" is the case VLC 3.0.24's FLAC_ParseSyncInfo refuses:
# a standard code below STREAMINFO's minimum. One JSON line per file. Row 642, continuation 17.
import json
import struct
import sys


def crc8(data):
    c = 0
    for b in data:
        c ^= b
        for _ in range(8):
            c = ((c << 1) ^ 0x07) & 0xFF if c & 0x80 else (c << 1) & 0xFF
    return c


def crc16(data):
    c = 0
    for b in data:
        c ^= b << 8
        for _ in range(8):
            c = ((c << 1) ^ 0x8005) & 0xFFFF if c & 0x8000 else (c << 1) & 0xFFFF
    return c


def utf8_len(b0):
    if b0 < 0x80:
        return 1
    for n in range(2, 8):
        if (b0 << n) & 0x80 == 0 and (b0 << (n - 1)) & 0x80:
            return n
    return 7


def header(buf, i, streaminfo):
    """Parse a frame header at i; return (block_size, code, header_len) or None when the CRC-8 does not hold."""
    if i + 6 > len(buf) or buf[i] != 0xFF or buf[i + 1] & 0xFE != 0xF8:
        return None
    code = buf[i + 2] >> 4
    rate_code = buf[i + 2] & 0x0F
    if code == 0 or rate_code == 15:
        return None
    n = utf8_len(buf[i + 4])
    j = i + 4 + n
    if code == 6:
        bs = buf[j] + 1; j += 1
    elif code == 7:
        bs = (buf[j] << 8 | buf[j + 1]) + 1; j += 2
    elif code == 1:
        bs = 192
    elif code <= 5:
        bs = 576 << (code - 2)
    else:
        bs = 256 << (code - 8)
    if rate_code == 12:
        j += 1
    elif rate_code in (13, 14):
        j += 2
    if j >= len(buf) or crc8(buf[i:j]) != buf[j]:
        return None
    return bs, code, j + 1 - i


def parse_streaminfo(b):
    minb, maxb = struct.unpack(">HH", b[0:4])
    x = int.from_bytes(b[10:18], "big")
    rate = x >> 44
    ch = ((x >> 41) & 7) + 1
    bps = ((x >> 36) & 31) + 1
    total = x & ((1 << 36) - 1)
    return {"min_blocksize": minb, "max_blocksize": maxb, "rate": rate, "channels": ch, "bps": bps, "total_samples": total}


def native(buf):
    pos = 4
    si = None
    while True:
        last, typ, size = buf[pos] >> 7, buf[pos] & 0x7F, int.from_bytes(buf[pos + 1:pos + 4], "big")
        if typ == 0:
            si = parse_streaminfo(buf[pos + 4:pos + 4 + size])
        pos += 4 + size
        if last:
            break
    frames = []
    i = pos
    while i < len(buf):
        h = header(buf, i, si)
        if not h:
            i += 1
            continue
        # the frame ends where the next header with a valid CRC-8 starts and the CRC-16 up to it holds, or at the end
        k = i + h[2] + 1
        end = None
        while k < len(buf):
            if buf[k] == 0xFF and k + 1 < len(buf) and buf[k + 1] & 0xFE == 0xF8 and header(buf, k, si):
                if crc16(buf[i:k - 2]) == int.from_bytes(buf[k - 2:k], "big"):
                    end = k
                    break
            k += 1
        if end is None:
            end = len(buf)
            if crc16(buf[i:end - 2]) != int.from_bytes(buf[end - 2:end], "big"):
                frames.append((h[0], h[1], "crc16-fails"))
                break
        frames.append((h[0], h[1], "ok"))
        i = end
    return si, frames


def ogg_packets(buf):
    pos, packets, cur, last_granule = 0, [], b"", None
    while pos + 27 <= len(buf) and buf[pos:pos + 4] == b"OggS":
        nseg = buf[pos + 26]
        granule = struct.unpack("<q", buf[pos + 6:pos + 14])[0]
        lace = buf[pos + 27:pos + 27 + nseg]
        p = pos + 27 + nseg
        for l in lace:
            cur += buf[p:p + l]
            p += l
            if l < 255:
                packets.append(cur)
                cur = b""
        if granule >= 0:
            last_granule = granule
        pos = p
    return packets, last_granule


def ogg(buf):
    packets, last_granule = ogg_packets(buf)
    first = packets[0]
    si = parse_streaminfo(first[17:51]) if first[:5] == b"\x7fFLAC" else None
    frames = []
    for p in packets[1:]:
        if len(p) > 1 and p[0] == 0xFF and p[1] & 0xFE == 0xF8:
            h = header(p, 0, si)
            frames.append((h[0], h[1], "ok") if h else (0, -1, "header-crc8-fails"))
    if si:
        si["last_granule"] = last_granule
    return si, frames


def main():
    for path in sys.argv[1:]:
        buf = open(path, "rb").read()
        if buf[:4] == b"fLaC":
            si, frames = native(buf)
            kind = "native"
        elif buf[:4] == b"OggS":
            si, frames = ogg(buf)
            kind = "ogg"
        else:
            print(json.dumps({"file": path, "error": "not FLAC"}))
            continue
        last = frames[-1] if frames else (0, -1, "none")
        std = last[1] not in (6, 7)
        print(json.dumps({"file": path.rsplit("/", 1)[-1], "kind": kind, **(si or {}), "frames": len(frames),
                          "sum_blocks": sum(f[0] for f in frames), "last_block": last[0],
                          "last_coded": "standard" if std else "explicit",
                          "short_standard": bool(si and std and last[0] < si["min_blocksize"]),
                          "bad_frames": sum(1 for f in frames if f[2] != "ok")}))


if __name__ == "__main__":
    main()
