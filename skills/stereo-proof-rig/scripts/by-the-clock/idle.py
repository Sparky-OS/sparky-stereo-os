#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Daniel Ramos (Capitain Jack)
# SPDX-License-Identifier: GPL-2.0-or-later
"""idle.py: what plasmashell does while nobody touches it (queue row 602, finding 1a: an entry by the clock must not poll).

snap PID FILE        per thread of PID: its name and its voluntary and involuntary context switches (a voluntary switch is the
                     thread going to sleep, so each is one wake-up after it); the process's read and write calls (/proc/PID/io)
report CASE_DIR...   per case, over the window between its measure snapshots (measure-0.json, measure-1.json), per minute:
                     wake-ups of the main thread and of all threads (meaningful only in a case run without strace), the turns
                     of the main thread's event loop (its poll calls), system calls of the main thread and of all threads (from
                     strace.txt, written by the plasmashell wrapper of case.sh STRACE=1, lines inside the window only), opens of
                     /proc files other than the process's own, connection attempts (one per socket) to port 6742 (OpenRGB's SDK server)
                     and to LACT's socket; JSON on stdout and a table on stderr
The counts are events, not times, so a busy machine does not change them; strace slows the traced process, not what it does."""
import json
import os
import re
import sys


def snap(pid, path):
    tasks = {}
    for tid in os.listdir(f"/proc/{pid}/task"):
        try:
            status = open(f"/proc/{pid}/task/{tid}/status").read()
        except OSError:
            continue
        field = dict(line.split(":\t", 1) for line in status.splitlines() if ":\t" in line)
        tasks[tid] = {"comm": field.get("Name", "").strip(), "voluntary": int(field["voluntary_ctxt_switches"]),
                      "involuntary": int(field["nonvoluntary_ctxt_switches"])}
    io = dict(line.split(": ") for line in open(f"/proc/{pid}/io").read().splitlines())
    with open(path, "w") as f:
        json.dump({"time": float(open("/proc/uptime").read().split()[0]), "epoch": __import__("time").time(), "pid": int(pid),
                   "tasks": tasks, "syscr": int(io["syscr"]), "syscw": int(io["syscw"])}, f)


CONNECT_FD = re.compile(r"connect\((\d+),")
LINE = re.compile(r"^(\d+)\s+(\d+\.\d+)\s+(?:<\.\.\. (\w+) resumed>|(\w+)\()")


def report(cases):
    out = {}
    for case in cases:
        if not os.path.isfile(os.path.join(case, "measure-1.json")):
            continue  # not a case folder, or a case that ended before its measurement (its log says why)
        a = json.load(open(os.path.join(case, "measure-0.json")))
        b = json.load(open(os.path.join(case, "measure-1.json")))
        minutes = (b["epoch"] - a["epoch"]) / 60
        pid = str(a["pid"])
        main_wake = b["tasks"][pid]["voluntary"] - a["tasks"][pid]["voluntary"]
        all_wake = sum(t["voluntary"] - a["tasks"][tid]["voluntary"] for tid, t in b["tasks"].items() if tid in a["tasks"])
        row = {"minutes": round(minutes, 3), "wakeups_main": round(main_wake / minutes, 1), "wakeups_all": round(all_wake / minutes, 1),
               "read_calls": round((b["syscr"] - a["syscr"]) / minutes, 1), "write_calls": round((b["syscw"] - a["syscw"]) / minutes, 1)}
        trace = os.path.join(case, "strace.txt")
        if os.path.exists(trace):
            total = main = proc = openrgb = lact = loop = 0
            names = {}
            last = {}  # (thread, descriptor, target): time of its last connect call
            for line in open(trace, errors="replace"):
                m = LINE.match(line)
                if not m or m.group(3):
                    continue  # a resumed half is the same call as its unfinished half
                if not a["epoch"] <= float(m.group(2)) <= b["epoch"]:
                    continue
                name = m.group(4)
                total += 1
                names[name] = names.get(name, 0) + 1
                if m.group(1) == pid:
                    main += 1
                    if name in ("poll", "ppoll"):
                        loop += 1  # one turn of the main thread's event loop: it slept and something woke it
                if name in ("openat", "open", "newfstatat", "statx", "readlink") and '"/proc/' in line and '"/proc/self' not in line \
                        and f'"/proc/{pid}/' not in line:
                    proc += 1
                if name == "connect" and ("htons(6742)" in line or "lactd.sock" in line):
                    # one attempt is one socket: Qt calls connect() a second time on a non-blocking socket within the same
                    # millisecond, and both calls answer EINPROGRESS (measured), so calls on one descriptor within 0.5 s count once
                    target = "openrgb" if "htons(6742)" in line else "lact"
                    fd = CONNECT_FD.match(line[line.index("connect("):])
                    key = (m.group(1), fd.group(1) if fd else "", target)
                    t = float(m.group(2))
                    if t - last.get(key, -1.0) > 0.5:
                        if target == "openrgb":
                            openrgb += 1
                        else:
                            lact += 1
                    last[key] = t
            row.update({"syscalls_main": round(main / minutes, 1), "syscalls_all": round(total / minutes, 1),
                        "proc_reads": round(proc / minutes, 1), "openrgb_connects": round(openrgb / minutes, 1),
                        "lact_connects": round(lact / minutes, 1), "loop_turns_main": round(loop / minutes, 1),
                        "top": sorted(((n, round(c / minutes, 1)) for n, c in names.items()), key=lambda x: -x[1])[:6]})
        out[os.path.basename(case.rstrip("/"))] = row
    json.dump(out, sys.stdout, indent=1)
    print()
    keys = ["wakeups_main", "wakeups_all", "loop_turns_main", "syscalls_main", "syscalls_all", "proc_reads", "openrgb_connects",
            "lact_connects"]
    print("case".ljust(28) + "".join(k.rjust(17) for k in keys), file=sys.stderr)
    for name, row in out.items():
        print(name.ljust(28) + "".join(str(row.get(k, "-")).rjust(17) for k in keys), file=sys.stderr)


if __name__ == "__main__":
    if sys.argv[1] == "snap":
        snap(sys.argv[2], sys.argv[3])
    else:
        report(sys.argv[2:])
