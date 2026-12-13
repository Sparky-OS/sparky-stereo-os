#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# anaglyph-kwin.py PAIR.png OUT.png [modern|crt]: the red-cyan picture Stereo KWin's anaglyph output makes of a full
# side by side pair, computed off the screen with KWin's own formula (src/opengl/anaglyph.frag and anaglyphmatrix.h of
# the published KWin +stereo3d78): each eye decoded to linear light (gamma 2.2, KWin's SDR transfer function), mixed as
# out = leftMatrix * left + rightMatrix * right with Dubois's least-squares matrices (modern screens: Zhang and McAllister;
# CRT: Sanders and McAllister; red/cyan glasses REEL3D 7003), negative values cut, encoded back. Not a scanout.
import sys
import numpy as np
from PIL import Image
MODERN = (np.array([[0.4154, 0.4710, 0.1669], [-0.0458, -0.0484, -0.0257], [-0.0547, -0.0615, 0.0128]]),
          np.array([[-0.0109, -0.0364, -0.0060], [0.3756, 0.7333, 0.0111], [-0.0651, -0.1287, 1.2971]]))
CRT = (np.array([[0.456, 0.500, 0.176], [-0.040, -0.038, -0.016], [-0.015, -0.021, -0.005]]),
       np.array([[-0.043, -0.088, -0.002], [0.378, 0.734, -0.018], [-0.072, -0.113, 1.226]]))
a = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float64) / 255.0
w = a.shape[1] // 2
lin = a ** 2.2
AL, AR = MODERN if (len(sys.argv) < 4 or sys.argv[3] == "modern") else CRT
mix = lin[:, :w] @ AL.T + lin[:, w:] @ AR.T
out = np.clip(np.maximum(mix, 0.0), 0.0, 1.0) ** (1 / 2.2)
Image.fromarray((out * 255 + 0.5).astype(np.uint8)).save(sys.argv[2], optimize=True)
print(sys.argv[2], out.shape[1], out.shape[0])
