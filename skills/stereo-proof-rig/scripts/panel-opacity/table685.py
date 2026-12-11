#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# table685.py ROWS_DIR: one line per row of queue row 685 (rows685.sh), from analyze685.py: each panel's place, the
# opacity Plasma reports, plasmashellrc's panelOpacity before the login (from the seed, when there was one) and after it,
# whether this row's update script ran, the panel's alpha with no window and with a window maximized (8-bit, the
# median of its glass), and on a 3D output the panel's own pixels that differ between the eyes. Prints Markdown, and
# writes ROWS_DIR/table.json.
import configparser
import json
import os
import subprocess
import sys

rows = sys.argv[1]
HERE = os.path.dirname(os.path.abspath(__file__))
lines = ["| Row | Panel | Plasma reports | panelOpacity before, after | update ran | alpha, no window | alpha, window maximized | 3D: glass pixels differing (black, white; window maximized), panel shift | exit |",
         "|---|---|---|---|---|---|---|---|---|"]
out = {}
for case in sorted(d for d in os.listdir(rows) if os.path.isdir(os.path.join(rows, d))):
    c = os.path.join(rows, case)
    if not os.path.exists(os.path.join(c, "state-end.json")):
        lines.append(f"| {case} | (no state: see its log) | | | | | | | |")
        continue
    a = json.loads(subprocess.run([sys.executable, os.path.join(HERE, "analyze685.py"), c], capture_output=True, text=True, check=True).stdout)
    before = {}
    pb = os.path.join(c, "plasmashellrc-before")
    if os.path.exists(pb):
        cp = configparser.ConfigParser(interpolation=None, strict=False)
        cp.optionxform = str
        cp.read_string(open(pb).read())
        for s in cp.sections():
            if s.startswith("PlasmaViews][Panel ") and "][" not in s[len("PlasmaViews]["):]:
                before[s[len("PlasmaViews]["):]] = cp[s].get("panelOpacity", "absent")
    ex = open(os.path.join(c, "row.txt")).read().split("exit ")[1].split()[0]
    st = a["state-end"]
    mx = a.get("max", [])
    for i, p in enumerate(st["panels"]):
        key = f"Panel {p['id']}"
        after = st["views"].get(key, {}).get("panelOpacity", "absent")
        def at(docks, where):  # the dock on that edge: the top one has the smallest y, the bottom one the largest
            if not docks:
                return None
            return sorted(docks, key=lambda d: d["frame"][1])[0 if where == "top" else -1]
        fr, mm = at(a.get("free", []), p["location"]), at(mx, p["location"])
        fa = "/".join(str(e["alpha8"]) for e in fr["eyes"]) if fr else ""
        ma = "/".join(str(e["alpha8"]) for e in mm["eyes"]) if mm else ""
        eyes = ""
        if mm and "eye_difference_own_px" in mm:
            eyes = f"{fr['eye_difference_own_px']['black']}, {fr['eye_difference_own_px']['white']}; {mm['eye_difference_own_px']['black']}, {mm['eye_difference_own_px']['white']} of {mm['panel_own_px']}, shift {mm.get('shift_right_minus_left')} ({mm.get('shift_error')})"
        lines.append(f"| {case} | {p['location']} | {p['opacity']} | {before.get(key, 'new account')}, {after} | {'yes' if st['update685'] else 'no'} | {fa} | {ma} | {eyes} | {ex} |")
    out[case] = a
# the desktops as the login made them: the probe's test walls later go through Plasma's Image
lines += ["", "| Row | Desktops after the login: wallpaper type, icon arrangement |", "|---|---|"]
for case in sorted(out):
    for st in ("state-start",):
        p = os.path.join(rows, case, st + ".json")
        if os.path.exists(p):
            ds = json.load(open(p)).get("desktops", [])
            lines.append(f"| {case} | " + "; ".join(f"{d['wallpaperPlugin']}, {d['arrangement'] or 'unset'}" for d in ds) + " |")
json.dump(out, open(os.path.join(rows, "table.json"), "w"))
print("\n".join(lines))
