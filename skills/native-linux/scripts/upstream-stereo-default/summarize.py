#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""summarize.py ROWS_DIR OUT_PREFIX: one line per row of row 819 (TSV and JSON lines) from the row's own files.

Per row: UTC start and end; Bino's own log lines (OpenGL Variant, Version, Renderer, Stereo, Bits, and every warning or
fatal line about stereo); its exit status when it ended by itself; the declarations (Wayland set_content requests, X11
stereo properties); and what the three captures hold (pair or one picture, each eye's kind, the square's shift against
the prediction, the vertical shift, differing pixels outside the film).
"""
import json, os, re, subprocess, sys

ROWS, OUT = sys.argv[1], sys.argv[2]
HERE = os.path.dirname(os.path.abspath(__file__))
windows = {}
for line in open(os.path.join(ROWS, "windows.tsv")):
    f = line.rstrip("\n").split("\t")
    windows[f[0]] = f


def read(path):
    try:
        return open(path, errors="replace").read()
    except OSError:
        return ""


def logline(text, key):
    m = re.search(r"^Bino: %s:\s*(.*)$" % re.escape(key), text, re.M)
    return m.group(1).strip() if m else None


rows = []
for name in sorted(windows):
    d = os.path.join(ROWS, name)
    blog = read(os.path.join(d, "bino.log")) + read(os.path.join(d, "program.err"))
    a = json.loads(subprocess.run([sys.executable, "-I", os.path.join(HERE, "analyse.py"), d], capture_output=True, text=True).stdout or "{}")
    caps = a.get("captures", [])
    w = windows[name]
    r = {"row": name, "start": w[1], "end": w[2], "card": w[3], "route": w[4], "output": w[5], "prog": w[6], "args": w[7],
         "launcher": w[8],
         "variant": logline(blog, "OpenGL Variant"), "version": logline(blog, "OpenGL Version"),
         "renderer": logline(blog, "OpenGL Renderer"), "stereo": logline(blog, "OpenGL Stereo"),
         "bits": logline(blog, "OpenGL Bits per Color"),
         "stereoLines": sorted(set(l.strip() for l in blog.splitlines()
                                   if re.search(r"stereo mode|falling back|not available|Insufficient OpenGL|EGLConfig|Failed to create", l))),
         "exit": read(os.path.join(d, "bino.exit")).strip(),
         "setContent": len(re.findall(r"-> kde_stereo_content_v1#\d+\.set_content\(3\)", read(os.path.join(d, "program.err")))),
         "x11": None, "captures": []}
    xp = read(os.path.join(d, "x11-props.json")).strip()
    if xp:
        try:
            x = json.loads(xp.splitlines()[-1])
            r["x11"] = {"supported": x.get("supported"), "declared": [
                {k: v for k, v in win["props"].items() if k.startswith("_KDE")} for win in x.get("windows", [])]}
        except Exception:
            r["x11"] = "unreadable"
    for c in caps:
        k = {"size": c["size"], "pair": c["pair"], "stereo": c["info"].get("stereo"), "stereoOutput": c["info"].get("stereoOutput")}
        for key in ("leftKind", "rightKind", "pictureKind", "shiftLeftMinusRight", "predictedShift", "verticalShift",
                    "pixelsDifferingOutsideFilm", "pixelsDifferingEyes", "anaglyphSquareShift"):
            if key in c:
                k[key] = c[key]
        if not c["pair"] and c.get("picture"):
            p = c["picture"]
            k["pictureColour"] = p.get("colour")
            k["pictureSquare"] = p.get("squareCentre")
            k["greenHighCentreX"] = p.get("greenHighCentreX")
            k["box"] = p.get("box")
        r["captures"].append(k)
    rows.append(r)

with open(OUT + ".jsonl", "w") as f:
    for r in rows:
        f.write(json.dumps(r) + "\n")


def seen(r):
    caps = r["captures"]
    if not caps:
        return "no capture"
    pairs = sum(1 for c in caps if c["pair"])
    c = caps[-1]
    if pairs == len(caps) and c.get("pixelsDifferingEyes") == 0:
        return "both eyes the same picture %s/%s: %s, red-cyan square shift %s (pred %s)" % (
            pairs, len(caps), c.get("leftKind"), c.get("anaglyphSquareShift"), c.get("predictedShift"))
    if pairs == len(caps):
        return "pair %s/%s, L %s, R %s, shift %s (pred %s), vert %s, outside %s" % (
            pairs, len(caps), c.get("leftKind"), c.get("rightKind"), c.get("shiftLeftMinusRight"), c.get("predictedShift"),
            c.get("verticalShift"), c.get("pixelsDifferingOutsideFilm"))
    if pairs == 0:
        return "one picture %s/%s: %s, square %s, red-cyan square shift %s (pred %s)" % (
            len(caps), len(caps), c.get("pictureKind"), c.get("pictureSquare"), c.get("anaglyphSquareShift"), c.get("predictedShift"))
    return "mixed: %d of %d pairs" % (pairs, len(caps))


with open(OUT + ".tsv", "w") as f:
    f.write("row\tstart\tend\tOpenGL Stereo\tVariant\tVersion\tRenderer\tset_content(3)\tX11 declared\texit\tstereo lines\tcaptures\n")
    for r in rows:
        x11 = ""
        if isinstance(r["x11"], dict):
            x11 = ";".join(",".join("%s=%s" % (k.replace("_KDE_NET_WM_STEREO_", ""), v) for k, v in dct.items()) for dct in r["x11"]["declared"]) or "none"
        f.write("\t".join(str(v) for v in (r["row"], r["start"], r["end"], r["stereo"], r["variant"], r["version"], r["renderer"],
                                           r["setContent"], x11, r["exit"], " | ".join(r["stereoLines"]), seen(r))) + "\n")
print("rows:", len(rows))
