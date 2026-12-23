#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""fmtcount.py ROWDIR...: the pixel formats plasmashell's window streams negotiated in each row (pw-dump), by views."""
import collections, glob, json, os, sys
total = collections.Counter()
for row in sys.argv[1:]:
    seen = collections.Counter()
    for f in glob.glob(os.path.join(row, "*pw*.json")):
        try:
            objs = json.load(open(f))
        except Exception:
            continue
        for o in objs:
            i = o.get("info") or {}
            pr = i.get("params") or {}
            if o["type"].endswith("Node") and (i.get("props") or {}).get("node.name") == "plasmashell":
                for fm in pr.get("Format") or []:
                    seen[(fm.get("views", 1), fm.get("format"), "dmabuf" if "modifier" in fm else "memory")] += 1
    if seen:
        for k in seen:
            total[(len(seen), k)] += 1
        if "-v" in os.environ.get("V", ""):
            print(os.path.basename(row), dict(seen))
for k, n in sorted(total.items(), key=str):
    print("rows with %d kinds in one process: views %s %s %s in %d rows" % (k[0], *k[1], n))
