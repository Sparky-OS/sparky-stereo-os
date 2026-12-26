#!/usr/bin/env python3
"""seed.py PATH LAYOUT ORDER [VIEWS]: keep a person's choice for PATH in the shared per-file store, through the
installed libstereo-policy (the store every program on the layer reads), as the layer's menu keeps it: LAYOUT and ORDER
are the stereo_policy_layout and stereo_policy_order numbers (1 0 is "Side by side, left eye first", 2 0 "Top and
bottom, left eye first"); VIEWS, when given, is the size of the views kept beside it (0 half, 1 full), through
stereo_policy_set_file_views(), which only a library that keeps the views' size has. Prints the entry as the library reads
it."""
import ctypes, sys


class Choice(ctypes.Structure):
    _fields_ = [('layout', ctypes.c_int), ('order', ctypes.c_int), ('anaglyph', ctypes.c_int), ('view', ctypes.c_int),
                ('swap_eyes', ctypes.c_int)]


lib = ctypes.CDLL('libstereo-policy.so.1', use_errno=True)
path = sys.argv[1].encode()
choice = Choice(int(sys.argv[2]), int(sys.argv[3]), 0, 0, 0)
if lib.stereo_policy_set_file_choice(path, ctypes.byref(choice)) != 0:
    sys.exit('the choice was not kept: errno %d' % ctypes.get_errno())
if len(sys.argv) > 4:
    if lib.stereo_policy_set_file_views(path, int(sys.argv[4])) != 0:
        sys.exit('the size was not kept: errno %d' % ctypes.get_errno())
read = Choice()
found = lib.stereo_policy_file_choice(path, ctypes.byref(read))
line = 'kept=%d layout=%d order=%d view=%d swap=%d' % (found, read.layout, read.order, read.view, read.swap_eyes)
if hasattr(lib, 'stereo_policy_file_views'):
    views = ctypes.c_int(-2)
    kept = lib.stereo_policy_file_views(path, ctypes.byref(views))
    line += ' views-kept=%d views=%d' % (kept, views.value)
print(line)
