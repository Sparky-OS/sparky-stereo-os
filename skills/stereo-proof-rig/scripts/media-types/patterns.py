#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""patterns.py: the reference pictures and sounds of the media-type matrix, and the checks that find them again.

  patterns.py quadrants PNG                write the reference: four coloured quadrants (red, green / blue, yellow)
  patterns.py find CAPTURE.png [X Y W H]   is the reference on screen? prints JSON: found, the four centroids, the area
  patterns.py eyes CAPTURE.png SHIFT       a side-by-side capture of a 3D screen: the reference in each eye, and the
                                           right eye's horizontal offset against the left (SHIFT is the sample's own)
  patterns.py level WAV                    the recorded sound: RMS in dBFS and the strongest frequency
  patterns.py midi OUT.mid | mod OUT.mod | dsf OUT.dsf | dff OUT.dff   write a sound file no program on the image writes:
                                           a 1 kHz tone (MIDI: a held note; MOD: a looped 1 kHz sample)
  patterns.py dff-refused OUT.dff          the same DFF with a header FFmpeg refuses (ABSS in 6 bytes, not 8)

A colour counts by hue: its own channels above the others by TOL (default 60), yellow's red and green together; a picture is found when every quadrant
covers at least 0.5 % of the area searched and the centroids keep their order (red left of green and above blue).
"""
import json, struct, sys, wave
import numpy as np

COLOURS = {"red": (224, 16, 16), "green": (16, 192, 16), "blue": (16, 48, 224), "yellow": (224, 208, 16)}
TOL = 60


def quadrants(out, w=1280, h=720):
    from PIL import Image
    a = np.zeros((h, w, 3), np.uint8)
    a[: h // 2, : w // 2] = COLOURS["red"]
    a[: h // 2, w // 2 :] = COLOURS["green"]
    a[h // 2 :, : w // 2] = COLOURS["blue"]
    a[h // 2 :, w // 2 :] = COLOURS["yellow"]
    Image.fromarray(a).save(out)


def centroids(a):
    res = {}
    total = a.shape[0] * a.shape[1]
    r, g, b = (a[:, :, i].astype(int) for i in range(3))
    # by hue, not by value: a translucent window, a colour-managed output or a tone-mapped HDR film moves the values
    masks = {"red": (r > g + TOL) & (r > b + TOL), "green": (g > r + TOL) & (g > b + TOL),
             "blue": (b > r + TOL) & (b > g + TOL), "yellow": (r > b + TOL) & (g > b + TOL) & (np.abs(r - g) < TOL)}
    for name in COLOURS:
        m = masks[name]
        n = int(m.sum())
        if n:
            ys, xs = np.nonzero(m)
            res[name] = {"x": float(xs.mean()), "y": float(ys.mean()), "share": n / total}
        else:
            res[name] = {"x": None, "y": None, "share": 0.0}
    ok = all(v["share"] >= 0.005 for v in res.values())
    if ok:
        r, g, b, y = (res[k] for k in ("red", "green", "blue", "yellow"))
        ok = r["x"] < g["x"] and r["y"] < b["y"] and b["x"] < y["x"] and g["y"] < y["y"]
    return ok, res


def find(path, box=None):
    from PIL import Image
    a = np.asarray(Image.open(path).convert("RGB"))
    if box:
        x, y, w, h = box
        a = a[y : y + h, x : x + w]
    ok, res = centroids(a)
    return {"found": ok, "quadrants": res}


def eyes(path, shift):
    from PIL import Image
    a = np.asarray(Image.open(path).convert("RGB"))
    half = a.shape[1] // 2
    left, right = a[:, :half], a[:, half:]
    okl, rl = centroids(left)
    okr, rr = centroids(right)
    out = {"left": okl, "right": okr, "sample_shift": shift}
    if okl and okr:
        out["offset_px"] = round(rr["red"]["x"] - rl["red"]["x"], 1)
        out["pair"] = abs(out["offset_px"]) >= 2
    else:
        out["pair"] = False
    return out


def level(path):
    with wave.open(path) as w:
        n, ch, sw, rate = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(n)
    dt = {2: np.int16, 4: np.int32}[sw]
    x = np.frombuffer(raw, dt).astype(np.float64) / float(2 ** (8 * sw - 1))
    x = x.reshape(-1, ch).mean(axis=1) if ch > 1 else x
    rms = float(np.sqrt(np.mean(x ** 2))) if x.size else 0.0
    db = 20 * np.log10(rms) if rms > 0 else -200.0
    freq = 0.0
    if x.size > rate // 4:
        # the loudest second, so the silence before and after the sound does not decide the frequency
        n1 = min(rate, x.size)
        e = np.convolve(x ** 2, np.ones(rate // 10), "valid")[:: rate // 10]
        i = int(np.argmax(e)) * (rate // 10)
        seg = x[max(0, min(i, x.size - n1)) : max(0, min(i, x.size - n1)) + n1]
        spec = np.abs(np.fft.rfft(seg * np.hanning(seg.size)))
        freq = float(np.argmax(spec[1:]) + 1) * rate / seg.size
    return {"rms_dbfs": round(db, 1), "peak_hz": round(freq), "seconds": round(n / rate, 2)}


def midi(out):
    # format 0, one track, 480 ticks a quarter note at 120 bpm: program 0, note 84 (C6, about 1047 Hz) held 3 s
    ev = bytes([0x00, 0xC0, 0x00, 0x00, 0x90, 84, 100]) + bytes([0x8B, 0x20, 0x80, 84, 0]) + bytes([0x00, 0xFF, 0x2F, 0x00])
    data = b"MThd" + struct.pack(">IHHH", 6, 0, 1, 480) + b"MTrk" + struct.pack(">I", len(ev)) + ev
    open(out, "wb").write(data)


def mod(out):
    # ProTracker M.K., 4 channels, one sample (8-bit signed, 1 kHz at the C-3 period 214, looped), one pattern of 64 rows
    period, rate = 214, 7093789.2 / (214 * 2)
    cycle = int(round(rate / 1000))
    smp = (np.sin(2 * np.pi * np.arange(cycle * 16) / cycle) * 100).astype(np.int8).tobytes()
    head = b"media-types tone".ljust(20, b"\0")
    s1 = b"tone".ljust(22, b"\0") + struct.pack(">HBBHH", len(smp) // 2, 0, 64, 0, len(smp) // 2)
    empty = b"\0" * 22 + struct.pack(">HBBHH", 0, 0, 0, 0, 1)
    order = bytes([1, 127]) + bytes([0]) + bytes(127)
    pat = bytearray()
    for row in range(64):
        for ch in range(4):
            if ch < 2 and row == 0:
                pat += bytes([(1 & 0xF0) | (period >> 8), period & 0xFF, (1 & 0x0F) << 4, 0])
            else:
                pat += b"\0\0\0\0"
    data = head + s1 + empty * 30 + order + b"M.K." + bytes(pat) + smp
    open(out, "wb").write(data)


def dsd_bits(seconds=3, rate=2822400):
    # first-order sigma-delta of a 1 kHz sine at half scale: DSD64
    t = np.arange(int(seconds * rate)) / rate
    x = 0.5 * np.sin(2 * np.pi * 1000 * t)
    bits = np.empty(x.size, np.uint8)
    acc = 0.0
    for i in range(x.size):
        acc += x[i] - (1.0 if acc >= 0 else -1.0)
        bits[i] = 1 if acc >= 0 else 0
    return bits


def dsf(out):
    rate, ch = 2822400, 2
    bits = dsd_bits(rate=rate)
    block = 4096
    nbytes = bits.size // 8
    nblocks = (nbytes + block - 1) // block
    # DSF: LSB first within a byte, channel blocks of 4096 bytes interleaved
    packed = np.packbits(bits[: nbytes * 8], bitorder="little")
    padded = np.zeros(nblocks * block, np.uint8)
    padded[:nbytes] = packed
    body = bytearray()
    for b in range(nblocks):
        chunk = padded[b * block : (b + 1) * block].tobytes()
        body += chunk * ch
    data_chunk = b"data" + struct.pack("<Q", 12 + len(body)) + bytes(body)
    fmt = b"fmt " + struct.pack("<QIIIIIIQII", 52, 1, 0, 2, ch, rate, 1, bits.size, block, 0)
    total = 28 + len(fmt) + len(data_chunk)
    head = b"DSD " + struct.pack("<QQQ", 28, total, 0)
    open(out, "wb").write(head + fmt + data_chunk)


def dff(out, abss=">HBBI"):
    rate, ch = 2822400, 2
    bits = dsd_bits(rate=rate)
    packed = np.packbits(bits[: (bits.size // 8) * 8], bitorder="big")
    inter = np.repeat(packed, ch).tobytes()
    def chunk(cid, body):
        pad = b"\0" if len(body) % 2 else b""
        return cid + struct.pack(">Q", len(body)) + body + pad
    prop = b"SND " + chunk(b"FS  ", struct.pack(">I", rate)) + chunk(b"CHNL", struct.pack(">H", ch) + b"SLFTSRGT") \
        + chunk(b"CMPR", b"DSD " + bytes([14]) + b"not compressed" + b"\0") + chunk(b"ABSS", struct.pack(abss, 0, 0, 0, 0))
    form = b"DSD " + chunk(b"FVER", struct.pack(">I", 0x01050000)) + chunk(b"PROP", prop) + chunk(b"DSD ", inter)
    open(out, "wb").write(b"FRM8" + struct.pack(">Q", len(form)) + form)


def dff_refused(out):
    # a DFF whose header FFmpeg's demuxer refuses (AVERROR_INVALIDDATA): its ABSS chunk in 6 bytes where DSDIFF has 8,
    # the form this script wrote until 2026-12-07; for the row of a file no demuxer reads (VLC's forced PS demuxer)
    dff(out, ">HBBH")


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "quadrants":
        quadrants(sys.argv[2], *(int(v) for v in sys.argv[3:5]))
    elif cmd == "find":
        print(json.dumps(find(sys.argv[2], [int(v) for v in sys.argv[3:7]] or None)))
    elif cmd == "eyes":
        print(json.dumps(eyes(sys.argv[2], float(sys.argv[3]))))
    elif cmd == "level":
        print(json.dumps(level(sys.argv[2])))
    elif cmd in ("midi", "mod", "dsf", "dff"):
        globals()[cmd](sys.argv[2])
    elif cmd == "dff-refused":
        dff_refused(sys.argv[2])
    else:
        sys.exit(__doc__)
