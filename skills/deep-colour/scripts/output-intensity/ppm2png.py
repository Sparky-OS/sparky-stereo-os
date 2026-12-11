"""ppm2png.py IN.ppm OUT.png [x y w h]: a 16-bit grab as an 8-bit PNG for reading (row 687 milestone 2)."""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import os
from measure import read_ppm
img = (read_ppm(sys.argv[1]) * 255 + 0.5).astype(np.uint8)
if len(sys.argv) > 3:
    x, y, w, h = map(int, sys.argv[3:7])
    img = img[y:y + h, x:x + w]
Image.fromarray(img).save(sys.argv[2])
