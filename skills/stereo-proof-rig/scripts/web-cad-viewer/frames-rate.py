#!/usr/bin/env python3
# frames-rate.py ROWDIR...: from a held-turn row (frames.js), the frames the page drew per second while the right button
# was held (from its press to its release), for each turn, and the longest gap between two drawn frames in it. Row 1207.
import json, os, sys
for d in sys.argv[1:]:
    out = {"row": os.path.basename(d.rstrip("/")), "turns": []}
    for n in ("frames1", "frames2"):
        p = os.path.join(d, n + ".json")
        if not os.path.exists(p):
            continue
        rec = json.loads(json.load(open(p)) or "{}")
        downs = [t for t, b in rec.get("downs", []) if b == 2]
        ups = [t for t, b in rec.get("ups", []) if b == 2]
        if not downs or not ups:
            out["turns"].append({"name": n, "error": "no press and release of the right button"}); continue
        t0, t1 = downs[-1], [u for u in ups if u > downs[-1]][0]
        fr = [t for t in rec["frames"] if t0 <= t <= t1]
        gaps = [b - a for a, b in zip(fr, fr[1:])]
        out["turns"].append({"name": n, "held_ms": t1 - t0, "frames": len(fr), "per_second": round(len(fr) / ((t1 - t0) / 1000), 1),
                             "longest_gap_ms": max(gaps) if gaps else None})
    print(json.dumps(out))
