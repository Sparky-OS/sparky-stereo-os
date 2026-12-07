#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""transmission-window-bits.py ROW_DIR [CEILING_BPS]: for every measured window of KRdp's transmission search in a rig row through a shaped link,
the size and rate cap, the pictures shown a second, what the link delivered to the receiver in that window (the relay's
per-second lines, matched on the monotonic clock both write), the bytes per shown picture, and the constant-bit-rate budget a
picture gets at that cap (CEILING_BPS / cap / 8). Also the steering's own lines when the build logs them. One JSON line a window."""
import json, re, sys
row = sys.argv[1]
ceiling = float(sys.argv[2]) if len(sys.argv) > 2 else 1920 * 1080 * 60000 * 12 / 100000
win = re.compile(r"\[\s*([\d.]+)\] org\.kde\.krdp: Transmission search: (\d+x\d+) sent .* at up to ([\d.]+) a second, numbers (\d): ([\d.]+) s, (\d+) encoded, (\d+) shown \(([\d.]+) a second\), (\d+) dropped: (held|not held)")
steer = re.compile(r"\[\s*([\d.]+)\] org\.kde\.krdp: (Rate steering: .*)")
link = re.compile(r"^\s*([\d.]+) to-receiver delivered (\d+) rate ([\d.]+) Mbit/s queued (\d+) stalls (\d+) mono ([\d.]+)")
samples = []
try:
    for line in open(f"{row}/link.log", errors="replace"):
        m = link.match(line)
        if m:
            samples.append((float(m.group(6)), int(m.group(2)), int(m.group(4))))
except FileNotFoundError:
    pass
def delivered(t0, t1):
    inside = [s for s in samples if t0 < s[0] <= t1]
    before = [s for s in samples if s[0] <= t0]
    if not inside or not before:
        return None, None
    return inside[-1][1] - before[-1][1], max(s[2] for s in inside)
steering = []
for line in open(f"{row}/server.log", errors="replace"):
    m = steer.search(line)
    if m:
        steering.append((float(m.group(1)), m.group(2)))
    m = win.search(line)
    if not m:
        continue
    t, size, cap, numbers, secs, enc, shown, rate, dropped, held = m.groups()
    t, secs, cap, shown = float(t), float(secs), float(cap), int(shown)
    b, q = delivered(t - secs, t)
    out = {"t": t, "size": size, "cap": cap, "numbers": int(numbers), "seconds": secs, "encoded": int(enc), "shown": shown,
           "shownPerSecond": float(rate), "dropped": int(dropped), "held": held == "held"}
    if b is not None:
        out.update({"linkMbps": round(b * 8 / secs / 1e6, 2), "bytesPerShown": round(b / max(shown, 1)), "queuedMax": q,
                    "cbrBytesPerPicture": round(ceiling / cap / 8)})
    out["steering"] = [s for tt, s in steering if t - secs < tt <= t][-2:]
    print(json.dumps(out))
