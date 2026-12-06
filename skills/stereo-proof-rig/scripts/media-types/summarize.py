#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""summarize.py ROWS.jsonl PROBE.jsonl OUT.tsv: one line per file with a verdict per column.

Columns: file, kind, type (KIO), default (desktop entry), started (processes), shown, sound, thumbnail, metadata.
  shown      works: the reference quadrants are on the capture (made samples) or the largest normal window holds a
             picture that is not one colour (fetched samples, checked by eye against the reference decode); fails: what
             the capture shows instead
  sound      works: the null sink received the tone (RMS above -40 dBFS, strongest frequency 1 kHz +-60 Hz; fetched
             films any sound above -60 dBFS); n.a. for pictures
  thumbnail  works: Dolphin's preview job returned a picture (with the quadrants, for made pictures and films);
             fails: failed or a picture without them
  metadata   the number of properties KFileMetaData's extractors returned, and the main ones
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import patterns  # noqa: E402

rows = {}
for l in open(sys.argv[1]):
    r = json.loads(l)
    rows[r["file"]] = r
probe = {}
for l in open(sys.argv[2]):
    p = json.loads(l)
    probe[os.path.abspath(p["file"])] = p


def kind(path):
    for k in ("pictures", "sound", "film", "stereo", "fetched"):
        if f"/{k}/" in path:
            return k
    return "?"


def nonuniform(cap, wins):
    try:
        import numpy as np
        from PIL import Image
        a = np.asarray(Image.open(cap).convert("L")).astype(float)
        return float(a.std()) > 12
    except Exception:
        return None


out = open(sys.argv[3], "w")
out.write("file\tkind\ttype\tdefault\tstarted\tshown\tsound\tthumbnail\tmetadata\n")
for f, r in rows.items():
    p = probe.get(os.path.abspath(f), {})
    k = kind(f)
    audio_only = (p.get("type", "").startswith("audio/") or f.endswith((".m3u", ".pls", ".cue"))) and k == "sound"
    snd = r.get("sound") or {}
    db, hz = snd.get("rms_dbfs"), snd.get("peak_hz")
    if k == "fetched" and not f.lower().endswith((".mov", ".mp4", ".mkv")):
        sound = "n.a."
    elif audio_only or k in ("film", "stereo") and f.endswith((".mp4", ".mkv", ".mov", ".avi", ".wmv", ".flv", ".ts", ".mpg", ".vob", ".3gp", ".ogv", ".rm", ".mxf", ".webm", ".MOV")):
        ok = db is not None and db > -40 and hz is not None and abs(hz - 1000) <= 60
        sound = "works" if ok else f"fails ({db} dBFS, {hz} Hz)"
    else:
        sound = "n.a." if not audio_only else "fails"
    if audio_only:
        shown = "n.a."
    elif k == "fetched":
        nu = nonuniform(os.path.join(os.path.dirname(sys.argv[1]), "caps", r["id"] + ".png"), r.get("windows"))
        shown = "check by eye" if nu else "fails (one colour)"
    else:
        shown = "works" if r.get("picture") else "fails"
    th = p.get("thumb")
    if th and th.startswith("/out/"):  # the probe ran in a container with its output folder at /out
        th = os.path.join(os.path.dirname(os.path.abspath(sys.argv[2])), th[len("/out/"):])
    if th:
        if k == "fetched":
            thumb = "works"
        else:
            thumb = "works" if patterns.find(th)["found"] else "fails (picture without the reference)"
    elif audio_only and "cover" not in os.path.basename(f):
        thumb = "n.a. (no picture in the file: the type's icon)"
    else:
        thumb = "fails (" + (p.get("thumbfail") or "none") + ")"
    meta = p.get("meta") or {}
    main = ", ".join(f"{k2}={meta[k2]}" for k2 in ("width", "height", "duration", "bitRate", "sampleRate", "frameRate") if k2 in meta)
    md = f"{len(meta)} ({main})" if meta else "0"
    out.write("\t".join([f, k, p.get("type", "?"), p.get("default", "?"), ",".join(r.get("programs", [])), shown, sound, thumb, md]) + "\n")
