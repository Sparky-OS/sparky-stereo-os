#!/usr/bin/env python3
# read-stats.py ROWDIR...: the read of row 1207's decision 1 from a row's log (browser-webglstereo.txt, MOZ_LOG
# WebGLStereo:5): the thread's time to issue each read and to take each answer (count, mean, most), how many frames later
# each answer was taken and where (a frame's first draw or a present), and the reads taken per route. One JSON line per row.
import json, re, sys
ISSUE = re.compile(r"scene read (\d+) issued at present (\d+): .* in ([0-9.]+) ms")
# Builds that time the whole issue, the state put back included, log it on a line of its own; when present it is used.
WHOLE = re.compile(r"scene read (\d+): the thread's time to issue it ([0-9.]+) ms")
TAKE = re.compile(r"(scene fit: |scene \(flat session\): ).*?read (\d+).*?taken (\d+) frames later at (a present|a frame's first draw)(?:; take ([0-9.]+) ms)?")
def stats(v):
    return {"count": len(v), "mean": round(sum(v) / len(v), 3) if v else None, "most": round(max(v), 3) if v else None}
for d in sys.argv[1:]:
    issue, whole, take, lag, where = [], [], [], [], {}
    route = {"camera": 0, "flat": 0}
    for line in open(d.rstrip("/") + "/browser-webglstereo.txt", errors="replace"):
        m = WHOLE.search(line)
        if m:
            whole.append(float(m.group(2)))
            continue
        m = ISSUE.search(line)
        if m:
            issue.append(float(m.group(3)))
            continue
        m = TAKE.search(line)
        if m:
            route["camera" if m.group(1).startswith("scene fit") else "flat"] += 1
            lag.append(int(m.group(3)))
            where[m.group(4)] = where.get(m.group(4), 0) + 1
            if m.group(5):
                take.append(float(m.group(5)))
    if whole:
        issue = whole
    first = issue[:1]
    print(json.dumps({"row": d, "issue_ms": stats(issue), "issue_ms_after_first": stats(issue[1:]), "first_issue_ms": first,
                      "take_ms": stats(take), "frames_later": stats([float(x) for x in lag]), "taken_at": where, "answers": route}))
