#!/usr/bin/env python3
"""rects.py CAPDIR NAME: the rectangles measure.py reads for one case, in output coordinates, shrunk inside each element.

The probe window's frame comes from KWin (NAME.windows.json, "Union depth probe"), the decoration from the frame and the
window's own size (side and bottom borders equal, the rest is the title bar), the elements Union draws inside the window
from the probe's own line (UL753RECTS in NAME.union.txt, window coordinates), KWin's tooltip from KWin's window list
(the popup of class qml). Prints NAME:x,y,w,h arguments, one per element, and a control on the window's label."""
import json
import sys

capdir, name = sys.argv[1], sys.argv[2]
wins = json.load(open(f'{capdir}/{name}.windows.json'))['windows']
probe = next(w for w in wins if w['caption'] == 'Union depth probe')
popup = next(w for w in wins if w['popup'] and w['cls'] == 'qml')
line = next(l for l in open(f'{capdir}/{name}.union.txt') if 'UL753RECTS' in l)
r = json.loads(line.split('UL753RECTS ', 1)[1])
fx, fy, fw, fh = probe['fg']
ww, wh = r['window']
side = (fw - ww) / 2
top = fh - wh - side
ox, oy = fx + side, fy + top
M = 10  # the margin kept inside each element: the shift of a popped element stays inside it


def inside(name, x, y, w, h):
    return f'{name}:{x + M:.0f},{y + M:.0f},{w - 2 * M:.0f},{h - 2 * M:.0f}'


args = [
    inside('union-menu', ox + r['unionMenu'][0], oy + r['unionMenu'][1], r['unionMenu'][2], r['unionMenu'][3]),
    inside('union-tooltip', ox + r['unionTip'][0], oy + r['unionTip'][1], r['unionTip'][2], r['unionTip'][3]),
    inside('kwin-tooltip', *popup['fg']),
    # the window's own label, at the screen with the active window
    f'window-label:{ox + 40:.0f},{oy + 28:.0f},330,20',
]
print(' '.join(args))
