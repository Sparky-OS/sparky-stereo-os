#!/usr/bin/env python3
"""predict.py OUTPUTS.json SUNK POPPED: the depth limits of the first output, asked of the one source itself.

Reads the output's physical size and current mode from kscreen-doctor -j, takes the display's kind as Stereo KWin's
displayDepth() does (an anaglyph mode: anaglyph; a mode KWin marks virtualStereo: headset; otherwise a framed screen;
no physical size: no factor), calls libstereo-policy's stereo_policy_display_depth() as KWin calls it (strength 100,
no override) and builds the person's SUNK and POPPED limits on it, as StereoDepth::sunkLimit()/poppedLimit() do:
limit times (the display's depth / the reference 10 and 4). Prints one JSON line: kind, size, factors and limits in
pixels of a view 1920 wide, and the parallax at the output's own width (exact, and rounded as KWin rounds it).
No number of this script's own enters: the reference 10 and 4 are the ones KWin divides by (s_referenceSunk/Popped)."""
import ctypes
import json
import math
import sys


class Depth(ctypes.Structure):
    _fields_ = [('sunk_px', ctypes.c_double), ('popped_px', ctypes.c_double),
                ('viewing_distance_mm', ctypes.c_int), ('size_known', ctypes.c_int)]


out = json.load(open(sys.argv[1]))['outputs'][0]
sunk_setting, popped_setting = float(sys.argv[2]), float(sys.argv[3])
mode = next(m for m in out['modes'] if str(m['id']) == str(out['currentModeId']))
mm = out['sizeMM']
width = mode['size']['width']
if mm['width'] <= 0 or mm['height'] <= 0:
    kind, factors, call = 'none (no physical size)', (1.0, 1.0), None
else:
    anaglyph = mode['stereo3D'] in (5, 6)
    kind = 'anaglyph' if anaglyph else ('headset' if mode.get('virtualStereo') else 'framed')
    lib = ctypes.CDLL('libstereo-policy.so.1')
    d = Depth()
    r = lib.stereo_policy_display_depth({'framed': 0, 'anaglyph': 1, 'headset': 2}[kind], mm['width'], mm['height'],
                                        ctypes.c_double(100), ctypes.c_double(0), ctypes.c_double(0), ctypes.byref(d))
    assert r == 0
    factors = (d.sunk_px / 10.0, d.popped_px / 4.0)
    call = {'sunk_px': d.sunk_px, 'popped_px': d.popped_px, 'viewing_distance_mm': d.viewing_distance_mm,
            'size_known': d.size_known}
sunk, popped = sunk_setting * factors[0], popped_setting * factors[1]
print(json.dumps({'output_width': width, 'sizeMM': mm, 'mode': {'stereo3D': mode['stereo3D'], 'virtualStereo': mode.get('virtualStereo')},
                  'kind': kind, 'policy': call, 'factor_sunk': factors[0], 'factor_popped': factors[1],
                  'sunk_limit': sunk, 'popped_limit': popped,
                  'popped_parallax_exact': popped * width / 1920, 'popped_parallax_kwin': int(math.floor(popped * width / 1920 + 0.5)),
                  'raw_popped_parallax_exact': popped_setting * width / 1920}))
