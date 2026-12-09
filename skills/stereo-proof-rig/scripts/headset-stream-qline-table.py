#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""headset-stream-qline-table.py BENCH.jsonl...: (the JSON lines of headset-stream-qbench-sized.py, cases named ENCODER-WxH-qN-CONTENT, CONTENT with "p" and the pan when the pan is not 4) the quantiser line per encoder, size and content variant (content and pan), then per codec.
A variant's line at a limit is the highest measured ceiling q such that q and every lower measured ceiling hold the limit
on the worst tenth (p90) of the accepted measure; '>=' when no measured ceiling above it fails (the true line may be
higher). The line of an encoder at a size is the lowest over its variants (every motion measured must hold); the line of a
codec is the lowest over its two encoders (KPipeWire does not say which it opened). Row 1034, continuation 22."""
import json, sys, collections
rows = [json.loads(l) for f in sys.argv[1:] for l in open(f) if l.strip().startswith('{')]
by = collections.defaultdict(dict)
for r in rows:
    if 'error' in r:
        print('ERROR', r); continue
    enc, size, q, content = r['case'].split('-')
    by[(enc, size, content)][int(q[1:])] = r['share10']['p90']
def line(d, limit):
    qs = sorted(d)
    best, bounded = None, False
    for q in qs:
        if d[q] <= limit:
            best = q
        else:
            bounded = True
            break
    return best, bounded
sizes = ['1920x1080', '1440x810', '1280x720', '960x540', '640x360']
codec = {'hevc_vaapi': 'hevc', 'hevc_nvenc': 'hevc', 'h264_vaapi': 'h264', 'h264_nvenc': 'h264'}
encline = {}
print('| Encoder | Size | Variant | p90 % per ceiling | 10 % line | 5 % line |')
print('| --- | --- | --- | --- | --- | --- |')
for enc in ['hevc_vaapi', 'hevc_nvenc', 'h264_vaapi', 'h264_nvenc']:
    for size in sizes:
        lines10, lines5 = [], []
        for (e, s, c), d in sorted(by.items()):
            if e != enc or s != size:
                continue
            l10, b10 = line(d, 10); l5, b5 = line(d, 5)
            lines10.append((l10, b10, c)); lines5.append((l5, b5, c))
            cells = ' '.join(f'q{q}:{d[q]}' for q in sorted(d))
            fmt = lambda l, b: '-' if l is None else (f'{l}' if b else f'>={l}')
            print(f'| {enc} | {size} | {c} | {cells} | {fmt(l10, b10)} | {fmt(l5, b5)} |')
        def low(ls):
            vals = [l for l, b, c in ls if l is not None]
            none = [c for l, b, c in ls if l is None]
            return (min(vals) if vals else None), none
        encline[(enc, size)] = (low(lines10), low(lines5))
print()
print('| Size | HEVC 10 % | HEVC 5 % | H.264 10 % | H.264 5 % | per encoder (10/5) |')
print('| --- | --- | --- | --- | --- | --- |')
for size in sizes:
    out, per = [], []
    for c in ('hevc', 'h264'):
        for k in (0, 1):
            measured = [encline[(e, size)][k][0] for e in codec if codec[e] == c and (e, size) in encline]
            vals = [v for v in measured if v is not None]
            # an encoder of the codec that holds the limit at no measured ceiling leaves the codec without a line there
            out.append('none' if None in measured else str(min(vals)) if vals else '-')
    for e in codec:
        if (e, size) in encline:
            (a, na), (b, nb) = encline[(e, size)]
            per.append(f'{e} {a}/{b}' + (f' (none holds 5 % in {",".join(nb)})' if nb else ''))
    print(f'| {size} | ' + ' | '.join(out) + ' | ' + '; '.join(per) + ' |')
