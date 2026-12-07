#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# chan.py WAV...: for each file and each channel, the RMS of the loudest second in dBFS, the strongest frequency of that
# second, and the share of that second's energy within 50 Hz of 1 kHz (1.0 = a clean 1 kHz tone, near 0 = noise or
# another sound), and "sounding": the seconds from the first to the last 10 ms window whose peak in any channel is
# above -60 dBFS (a recording of a 3 s file played whole sounds 3 s). Reads 16, 24 and 32 bit integer PCM and 32 bit float WAV (format 3 or extensible float). One JSON line
# per file. Row 642, continuation 15: the sound findings (Speex noise, mono TTA, Ogg FLAC level).
import json
import struct
import sys

import numpy as np


def read_wav(path):
    data = open(path, "rb").read()
    if data[:4] != b"RIFF" or data[8:12] != b"WAVE":
        raise ValueError("not a RIFF WAVE file")
    pos, fmt, frames = 12, None, None
    while pos + 8 <= len(data):
        cid, size = data[pos:pos + 4], struct.unpack("<I", data[pos + 4:pos + 8])[0]
        body = data[pos + 8:pos + 8 + size]
        if cid == b"fmt ":
            tag, ch, rate = struct.unpack("<HHI", body[:8])
            bits = struct.unpack("<H", body[14:16])[0]
            if tag == 0xFFFE and len(body) >= 26:
                tag = struct.unpack("<H", body[24:26])[0]
            fmt = (tag, ch, rate, bits)
        elif cid == b"data":
            # a stream written while it plays may say 0 or 0xFFFFFFFF here: take what the file holds
            frames = data[pos + 8:] if size in (0, 0xFFFFFFFF) or pos + 8 + size > len(data) else body
            break
        pos += 8 + size + (size & 1)
    if fmt is None or frames is None:
        raise ValueError("no fmt or data chunk")
    tag, ch, rate, bits = fmt
    if tag == 3 and bits == 32:
        x = np.frombuffer(frames[: len(frames) // 4 * 4], "<f4").astype(np.float64)
    elif bits == 16:
        x = np.frombuffer(frames[: len(frames) // 2 * 2], "<i2").astype(np.float64) / 32768.0
    elif bits == 24:
        b = np.frombuffer(frames[: len(frames) // 3 * 3], np.uint8).reshape(-1, 3).astype(np.int32)
        v = b[:, 0] | (b[:, 1] << 8) | (b[:, 2] << 16)
        v = np.where(v & 0x800000, v - 0x1000000, v)
        x = v.astype(np.float64) / 8388608.0
    elif bits == 32:
        x = np.frombuffer(frames[: len(frames) // 4 * 4], "<i4").astype(np.float64) / 2147483648.0
    else:
        raise ValueError(f"format {tag} with {bits} bits not read")
    n = x.size // ch
    return x[: n * ch].reshape(n, ch), rate


def measure(x, rate):
    out = []
    for c in range(x.shape[1]):
        s = x[:, c]
        if s.size < rate // 4:
            out.append({"rms_dbfs": None})
            continue
        n1 = min(rate, s.size)
        step = max(1, rate // 10)
        e = np.convolve(s ** 2, np.ones(step), "valid")[::step]
        i = int(np.argmax(e)) * step
        i = max(0, min(i, s.size - n1))
        seg = s[i:i + n1]
        rms = float(np.sqrt(np.mean(seg ** 2)))
        spec = np.abs(np.fft.rfft(seg * np.hanning(seg.size))) ** 2
        f = np.fft.rfftfreq(seg.size, 1.0 / rate)
        peak = float(f[int(np.argmax(spec[1:])) + 1])
        tot = float(spec[1:].sum())
        near = float(spec[(f > 950) & (f < 1050)].sum())
        out.append({"rms_dbfs": round(20 * np.log10(rms), 1) if rms > 0 else -200.0,
                    "peak_hz": round(peak), "tone_share": round(near / tot, 3) if tot > 0 else 0.0})
    return out


def sounding(x, rate):
    w = max(1, rate // 100)
    n = x.shape[0] // w
    if n == 0:
        return 0.0
    peaks = np.abs(x[: n * w]).reshape(n, w, x.shape[1]).max(axis=(1, 2))
    loud = np.nonzero(peaks > 10 ** (-60 / 20))[0]
    return round(float((loud[-1] - loud[0] + 1) * w / rate), 2) if loud.size else 0.0


def main():
    for p in sys.argv[1:]:
        try:
            x, rate = read_wav(p)
            print(json.dumps({"file": p, "rate": rate, "channels": x.shape[1], "seconds": round(x.shape[0] / rate, 2),
                              "sounding": sounding(x, rate), "per_channel": measure(x, rate)}))
        except Exception as e:  # one bad file does not stop the others; its reason is printed
            print(json.dumps({"file": p, "error": str(e)}))


if __name__ == "__main__":
    main()
