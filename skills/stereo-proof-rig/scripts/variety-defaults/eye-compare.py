#!/usr/bin/env python3
"""eye-compare.py CAPTURE SCREEN_W SOURCE: what a ScreenShot2 capture shows of SOURCE, measured against predictions.

A capture twice the screen's width holds both eyes, left eye first; one the screen's width is one picture. Each eye is
compared with the pictures it could be, each filled to the eye as Plasma fills a wallpaper by default (scaled to cover,
centred, cropped; PreserveAspectCrop): "whole" (SOURCE as one picture) and, for a pair, "left" and "right" (its views).
The pair's views come from the file's own mark first (PNG sTER, PNG Extensions 1.4.0 section 3.6: mode 0 the right
eye's picture first, mode 1 the left eye's, padding = 15 - ((W - 1) mod 16)), then Variety's metadata (Xmp.variety.stereo),
then the extension (.jps, right eye first). Prints the mean absolute difference (0..255, at 480x270) against each
prediction and the closest, then the horizontal shift between the two eyes by phase correlation (positive: the right
eye's content lies further right) beside the same shift measured between the source's own views."""
import struct, sys
import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
cap = Image.open(sys.argv[1]).convert("RGB")
sw = int(sys.argv[2])
src_path = sys.argv[3]
W, H = cap.size
eyes = [("left eye", cap.crop((0, 0, sw, H))), ("right eye", cap.crop((sw, 0, 2 * sw, H)))] if W >= 2 * sw \
    else [("one picture", cap)]
eye_w, eye_h = eyes[0][1].size


def ster_mode(path):
    with open(path, "rb") as f:
        data = f.read(1 << 20)
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    i = 8
    while i + 8 <= len(data):
        n, t = struct.unpack(">I4s", data[i : i + 8])
        if t == b"sTER":
            return data[i + 8]
        if t == b"IDAT":
            return None
        i += 12 + n
    return None


def layout_of(path):
    mode = ster_mode(path)
    if mode in (0, 1):
        return ("right", "left") if mode == 0 else ("left", "right"), "sTER mode %d" % mode
    try:
        from variety.Util import Util
        meta = Util.read_metadata(path) or {}
    except Exception:
        meta = {}
    if not meta.get("stereo"):
        try:  # Variety's own sidecar, where its metadata goes when the XMP write fails
            import json
            with open(path + ".metadata.json") as f:
                meta = json.load(f)
        except Exception:
            pass
    if meta.get("stereo") == "sideBySideLeftFirst":
        return ("left", "right"), "Variety metadata"
    if meta.get("stereo") == "sideBySideRightFirst":
        return ("right", "left"), "Variety metadata"
    if path.lower().endswith(".jps"):
        return ("right", "left"), "extension .jps"
    return None, "none"


def fill(im, w, h):
    s = max(w / im.width, h / im.height)
    sw2, sh2 = max(w, round(im.width * s)), max(h, round(im.height * s))
    im = im.resize((sw2, sh2), Image.BILINEAR)
    x, y = (sw2 - w) // 2, (sh2 - h) // 2
    return im.crop((x, y, x + w, y + h))


def small(im):
    return np.asarray(im.resize((480, 270), Image.BILINEAR), dtype=np.float32)


def shift(a, b):
    """Phase correlation over the three channels together (a red bar and a green one can share a luminance)."""
    a = np.asarray(a, dtype=np.float32)
    b = np.asarray(b, dtype=np.float32)
    win = np.outer(np.hanning(a.shape[0]), np.hanning(a.shape[1]))
    r = 0
    for ch in range(3):
        x, y = a[..., ch], b[..., ch]
        r = r + np.fft.fft2((x - x.mean()) * win).conj() * np.fft.fft2((y - y.mean()) * win)
    r /= np.abs(r) + 1e-9
    c = np.fft.fftshift(np.real(np.fft.ifft2(r)))
    cy, cx = c.shape[0] // 2, c.shape[1] // 2
    # a plausible shift only: up to 96 px across and 16 px up or down (a wallpaper's plane and a pair's disparity)
    win = c[cy - 16 : cy + 17, cx - 96 : cx + 97]
    dy, dx = np.unravel_index(np.argmax(win), win.shape)
    return int(dx - 96), int(dy - 16), float(win.max())


src = Image.open(src_path).convert("RGB")
order, why = layout_of(src_path)
preds = {"whole": fill(src, eye_w, eye_h)}
views = {}
if order:
    pad = 15 - ((src.width - 1) % 16) if why.startswith("sTER") else 0
    if pad > 7:
        pad = 0
    half = (src.width - pad) // 2
    first, second = src.crop((0, 0, half, src.height)), src.crop((half + pad, 0, src.width, src.height))
    views = {order[0]: first, order[1]: second}
    preds["left"] = fill(views["left"], eye_w, eye_h)
    preds["right"] = fill(views["right"], eye_w, eye_h)
parts = ["capture %dx%d, source %dx%d, layout from %s" % (W, H, src.width, src.height, why)]
def aligned_mad(eye, pred):
    """The difference after moving the prediction to where the eye shows it (a plane's shift is not a difference)."""
    dx, dy, _ = shift(pred, eye)
    a = np.asarray(eye, dtype=np.float32)
    b = np.roll(np.asarray(pred, dtype=np.float32), (dy, dx), axis=(0, 1))
    m = 64 + max(abs(dx), abs(dy))
    return float(np.abs(a[m:-m, m:-m] - b[m:-m, m:-m]).mean()), dx


for name, eye in eyes:
    mad = {k: aligned_mad(eye, v) for k, v in preds.items()}
    best = min(mad, key=lambda k: mad[k][0])
    parts.append("%s: closest %s (%s)" % (name, best, ", ".join("%s %.1f at %+d" % (k, v[0], v[1])
                                                                for k, v in sorted(mad.items()))))
if len(eyes) == 2:
    dx, dy, p = shift(eyes[0][1], eyes[1][1])
    parts.append("eye shift %+d,%+d px (peak %.2f)" % (dx, dy, p))
if views:
    dx, dy, p = shift(preds["left"], preds["right"])
    parts.append("source views' shift %+d,%+d px (peak %.2f)" % (dx, dy, p))
print("; ".join(parts))
