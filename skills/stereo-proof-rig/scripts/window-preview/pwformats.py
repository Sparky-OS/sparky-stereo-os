#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""pwformats.py ROWDIR...: the negotiated format of every video stream node in each hover pw-dump of a row 1309 row:
(node name, media class, size, views, multiview mode and flags, pixel format, modifier, kwin.screencast.stereo-layout),
as a sorted list per capture, so two rows (base and final) can be compared line for line."""
import glob, json, os, sys

def rows_of(path):
    out = []
    for o in json.load(open(path)):
        if o.get('type') != 'PipeWire:Interface:Node':
            continue
        info = o.get('info') or {}
        props = info.get('props') or {}
        for f in (info.get('params') or {}).get('Format') or []:
            if f.get('mediaType') != 'video':
                continue
            size = f.get('size') or {}
            out.append('%s %s %dx%d views=%s mode=%s flags=%r format=%s modifier=%s layout=%s' % (
                props.get('node.name'), props.get('media.class'), size.get('width', 0), size.get('height', 0),
                f.get('views'), f.get('multiviewMode'), f.get('multiviewFlags'), f.get('format'), f.get('modifier'),
                props.get('kwin.screencast.stereo-layout', '-')))
    return sorted(out)

for row in sys.argv[1:]:
    for p in sorted(glob.glob(os.path.join(row, 'hover-*-pw-dump.json'))):
        print('== %s/%s' % (os.path.basename(row.rstrip('/')), os.path.basename(p)))
        for line in rows_of(p):
            print('  ' + line)
