#!/usr/bin/python3 -I
"""Row 888, step 5: compare what two runs of the two-encodes harness wrote (KPipeWire +stereo3d20 against +stereo3d21,
and +20 against +20 for the noise between two runs), for a consumer that never names a frame packing.

For each file (encoded-main.h264, encoded-baseline.h264: one packet per access unit, split by the harness's .jsonl of
packet sizes; record.h264: the MP4's video as Annex B, split at each access unit delimiter or first slice):
  - the sequence and picture parameter sets, byte for byte;
  - the SEI payload types of every access unit (H.264 7.3.2.3.1: 0xFF bytes summed, then the last byte), and whether
    any is a frame packing arrangement (payload type 45, D.1.26);
  - every SEI payload, byte for byte (x264 writes its options in payload type 5, so an option changed shows there);
  - the NAL unit types of every access unit, in order, among the units both runs have;
  - the positions of the IDR pictures;
  - as measures only: the number of access units, and how many leading units are byte-identical. Slices are not compared
    byte for byte: two runs of the same build already differ there (the picture taken at the first frame is not the same
    moment; measured on 2026-12-18 between two runs of +stereo3d20, compare the noise pair first).
Prints one line per file and a check for each claim, then a verdict line. Usage: compare.py DIR_A DIR_B [LABEL]
"""
import json
import os
import sys


def nals(data):
    """Annex B NAL units (start code 00 00 01 or 00 00 00 01), as bytes without the start code."""
    out = []
    i = 0
    n = len(data)
    starts = []
    while i < n - 2:
        if data[i] == 0 and data[i + 1] == 0 and data[i + 2] == 1:
            starts.append(i + 3)
            i += 3
        else:
            i += 1
    for k, s in enumerate(starts):
        e = starts[k + 1] - 3 if k + 1 < len(starts) else n
        while e > s and data[e - 1] == 0:
            e -= 1
        out.append(data[s:e])
    return out


def unescape(b):
    out = bytearray()
    zeros = 0
    for x in b:
        if zeros >= 2 and x == 3:
            zeros = 0
            continue
        out.append(x)
        zeros = zeros + 1 if x == 0 else 0
    return bytes(out)


def sei_payloads(rbsp):
    out = []
    i = 0
    while i < len(rbsp) and not (i == len(rbsp) - 1 and rbsp[i] == 0x80):
        t = 0
        while i < len(rbsp) and rbsp[i] == 0xFF:
            t += 255
            i += 1
        if i >= len(rbsp):
            break
        t += rbsp[i]
        i += 1
        size = 0
        while i < len(rbsp) and rbsp[i] == 0xFF:
            size += 255
            i += 1
        if i >= len(rbsp):
            break
        size += rbsp[i]
        i += 1
        out.append((t, bytes(rbsp[i:i + size])))
        i += size
    return out


def sei_types(rbsp):
    types = []
    i = 0
    while i < len(rbsp) and not (i == len(rbsp) - 1 and rbsp[i] == 0x80):
        t = 0
        while i < len(rbsp) and rbsp[i] == 0xFF:
            t += 255
            i += 1
        if i >= len(rbsp):
            break
        t += rbsp[i]
        i += 1
        size = 0
        while i < len(rbsp) and rbsp[i] == 0xFF:
            size += 255
            i += 1
        if i >= len(rbsp):
            break
        size += rbsp[i]
        i += 1
        types.append(t)
        i += size
    return types


def access_units(path):
    data = open(path, 'rb').read()
    sizes_path = path.replace('.h264', '.h264.jsonl')
    units = []
    if os.path.exists(sizes_path):
        off = 0
        for line in open(sizes_path):
            size = json.loads(line)['size']
            units.append(data[off:off + size])
            off += size
        return units
    # the record's Annex B: a new access unit at an access unit delimiter, or at a slice whose first_mb_in_slice is 0
    # after a slice (first byte of the slice data's ue(v) is 1 for first_mb 0)
    cur = []
    seen_slice = False
    for nal in nals(data):
        t = nal[0] & 0x1F
        starts = t == 9 or (t in (1, 5) and seen_slice and len(nal) > 1 and nal[1] & 0x80) or (t in (6, 7, 8) and seen_slice)
        if starts and cur:
            units.append(b''.join(b'\x00\x00\x00\x01' + x for x in cur))
            cur = []
            seen_slice = False
        cur.append(nal)
        if t in (1, 5):
            seen_slice = True
    if cur:
        units.append(b''.join(b'\x00\x00\x00\x01' + x for x in cur))
    return units


def describe(units):
    d = {'units': len(units), 'idr': [], 'sei': [], 'sps': set(), 'pps': set(), 'fp': 0, 'payloads': set(), 'shape': []}
    for k, u in enumerate(units):
        types = []
        d['shape'].append(tuple(nal[0] & 0x1F for nal in nals(u)))
        for nal in nals(u):
            t = nal[0] & 0x1F
            if t == 5 and k not in d['idr']:
                d['idr'].append(k)
            if t == 7:
                d['sps'].add(nal)
            if t == 8:
                d['pps'].add(nal)
            if t == 6:
                types.extend(sei_types(unescape(nal[1:])))
                d['payloads'].update(sei_payloads(unescape(nal[1:])))
        d['sei'].append(types)
        if 45 in types:
            d['fp'] += 1
    return d


def main():
    a_dir, b_dir = sys.argv[1], sys.argv[2]
    label = sys.argv[3] if len(sys.argv) > 3 else f'{a_dir} against {b_dir}'
    results = []
    print(f'comparing {label}')
    for name in ('encoded-main.h264', 'encoded-baseline.h264', 'record.h264'):
        pa, pb = os.path.join(a_dir, name), os.path.join(b_dir, name)
        if not (os.path.exists(pa) and os.path.exists(pb)):
            print(f'FAIL {name}: missing in one run ({os.path.exists(pa)}, {os.path.exists(pb)})')
            results.append(False)
            continue
        ua, ub = access_units(pa), access_units(pb)
        da, db = describe(ua), describe(ub)
        n = min(len(ua), len(ub))
        same = 0
        while same < n and ua[same] == ub[same]:
            same += 1
        sei_a = sorted({t for s in da['sei'] for t in s})
        sei_b = sorted({t for s in db['sei'] for t in s})
        print(f"{name}: access units {da['units']} and {db['units']}; IDR at {da['idr'][:8]} and {db['idr'][:8]}; SEI payload types "
              f"{sei_a} and {sei_b}; frame packing SEI in {da['fp']} and {db['fp']} units; the first {same} of {n} units byte-identical")
        checks = [
            ('the sequence and picture parameter sets are byte-identical', da['sps'] == db['sps'] and da['pps'] == db['pps'] and bool(da['sps'])),
            ('the same SEI payload types are written', sei_a == sei_b),
            ('no frame packing SEI (payload type 45) in either', da['fp'] == 0 and db['fp'] == 0),
            ('every SEI payload is byte-identical (the set of distinct payloads)', da['payloads'] == db['payloads']),
            ('every access unit has the same NAL unit types in the same order, among the units both have', da['shape'][:n] == db['shape'][:n]),
            ('the IDR pictures stand at the same places among the units both have',
             [k for k in da['idr'] if k < n] == [k for k in db['idr'] if k < n]),
        ]
        for words, ok in checks:
            print(f"{'PASS' if ok else 'FAIL'} {name}: {words}")
            results.append(ok)
    print(f"VERDICT: {'PASS' if all(results) else 'FAIL'} ({sum(results)} of {len(results)} checks)")
    return 0 if all(results) else 1


if __name__ == '__main__':
    sys.exit(main())
