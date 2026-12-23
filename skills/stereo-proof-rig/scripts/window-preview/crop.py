# SPDX-License-Identifier: MIT
# crop.py ROWDIR CAPTURE OUT.png: the tooltip of a hover capture, left eye beside right eye (10 px white gap), for a person to look at.
import json, sys
from PIL import Image
d, cap, out = sys.argv[1:4]
im = Image.open(f'{d}/{cap}.png')
w = json.load(open(f'{d}/{cap}-windows.json'))['windows']
x, y, ww, hh = [x for x in w if x.get('tooltip')][-1]['fg']
x -= 1920 * (cap.startswith('hover-s1'))
eye = im.size[0] // 2 if im.size[0] > 1920 else 0
L = im.crop((x, y, x + ww, y + hh)); R = im.crop((eye + x, y, eye + x + ww, y + hh)) if eye else L
o = Image.new('RGB', (ww * 2 + 10, hh), (255, 255, 255)); o.paste(L, (0, 0)); o.paste(R, (ww + 10, 0)); o.save(out)
print(o.size)
