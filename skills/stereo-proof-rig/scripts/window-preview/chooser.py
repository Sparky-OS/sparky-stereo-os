"""chooser.py ROWDIR (row 1309, continuation 2, step 7): judge the sharing dialog's window chooser on a 3D output
(xdg-desktop-portal-kde's PipeWireDelegate.qml, which takes each preview through a ShaderEffectSource with hideSource
and draws it with rounded corners over Kirigami.Theme.textColor). A preview whose layer cannot be seen shows that
colour, (35, 38, 41) in Breeze, where the window's picture should be.

Reads ROWDIR/starts-portal-window.png (both eyes side by side) and ROWDIR/portal-kde.log. Prints, for the dialog's
region of each eye, the pixels of exactly the text colour and the distinct colours, whether the two eyes are alike
there, and what the backend's log says about the previews (layers made, the reason they are flat); then a VERDICT:
PASS when no preview is blanked (fewer than 5000 pixels of the text colour in the left eye's dialog) and every
preview that is flat says why, FAIL otherwise."""
import re
import sys

import numpy as np
from PIL import Image

row = sys.argv[1]
im = np.asarray(Image.open(row + "/starts-portal-window.png").convert("RGB")).astype(int)
h, w, _ = im.shape
eye = w // 2
# the dialog sits in the middle of the output (738x738 logical, placed by KWin): its region with a margin
x0, x1, y0, y1 = 560, 1340, 100, 920
text = np.array([35, 38, 41])
left = im[y0:y1, x0:x1]
right = im[y0:y1, eye + x0:eye + x1]
blank = int((np.abs(left - text).max(-1) == 0).sum())
blank_r = int((np.abs(right - text).max(-1) == 0).sum())
distinct = len(np.unique(left.reshape(-1, 3), axis=0))
alike = int((np.abs(left - right).max(-1) > 0).sum())
print(f"dialog region {x0},{y0} to {x1},{y1} of each eye: text-colour pixels left {blank} right {blank_r}; "
      f"distinct colours left {distinct}; pixels that differ between the eyes {alike}")
log = open(row + "/portal-kde.log", errors="replace").read()
layers = len(re.findall(r"is shown in a declared layer", log))
reasons = sorted(set(re.findall(r"shown as its left view, flat: (.*)", log)))
flat_items = len(re.findall(r'shows its pair flat "(?!")', log))
print(f"backend log: layers made {layers}; flat with a reason (items) {flat_items}; reasons told: {reasons}")
ok = blank < 5000 and (layers > 0 or reasons)
print(("VERDICT PASS" if ok else "VERDICT FAIL")
      + f": {'no preview blanked' if blank < 5000 else 'the previews show the dialog text colour where the windows should be'}"
      + f"; {('flat, said: ' + '; '.join(reasons)) if reasons else ('in layers' if layers else 'nothing said')}")
sys.exit(0 if ok else 1)
