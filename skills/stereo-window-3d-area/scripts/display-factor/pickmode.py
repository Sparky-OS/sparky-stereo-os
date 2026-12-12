#!/usr/bin/env python3
"""pickmode.py OUTPUTS.json STEREO3D: print the id of the first output's mode whose stereo3D value is STEREO3D (kscreen-doctor -j;
the virtual output's 3D twins all share the 2D mode's name: 1 side by side (half), 2 top and bottom, 5 and 6 anaglyph).
pickmode.py --current OUTPUTS.json: print the first output's current mode (id, name, size), its physical size and the
mode's stereo fields, as one JSON line; exit 1 when the output or its current mode is missing."""
import json
import sys

if sys.argv[1] == '--current':
    out = json.load(open(sys.argv[2]))['outputs'][0]
    mode = next((m for m in out['modes'] if str(m['id']) == str(out.get('currentModeId'))), None)
    if mode is None:
        sys.exit(1)
    print(json.dumps({'output': out.get('name'), 'mode': mode, 'sizeMM': out.get('sizeMM'),
                      'stereo': {k: v for k, v in out.items() if 'stereo' in k.lower() or 'anaglyph' in k.lower()}}))
    sys.exit(0)
out = json.load(open(sys.argv[1]))['outputs'][0]
for m in out['modes']:
    if str(m.get('stereo3D')) == sys.argv[2]:
        print(m['id'])
        sys.exit(0)
sys.exit(1)
