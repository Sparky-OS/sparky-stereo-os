#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""A program on another computer that tries to read the shared location: it connects to the KDE Connect computer's
port 10110 from an address that is not one of that computer's own, again and again, and logs what it gets.

It runs in a container of its own (kdeconnect-case.sh with FAR=1): its own network namespace (--network none) and the
row's PID namespace, so the row's root can move the far end of the row's veth pair into it by this program's PID. It
writes its PID to READY_DIR/pid, waits for READY_DIR/link-moved, gives the veth end ADDR/24 and brings it up, writes
READY_DIR/far-ready, then for SECONDS: connects to TO:PORT (refused, or accepted), reads until the computer closes the
connection or 15 s pass, and logs one JSON line per attempt: whether it connected, the bytes and NMEA sentences it read,
the first sentence, and how it ended (closed, reset, still open after 15 s).

Usage: far-consumer.py --addr ADDR --to HOST --port PORT --seconds N --log FILE --ready-dir DIR [--dev DEV]
"""
import argparse
import json
import os
import socket
import subprocess
import sys
import time


def log(f, **fields):
    fields["t"] = round(time.time(), 3)
    f.write(json.dumps(fields) + "\n")
    f.flush()


def attempt(host, port):
    out = {"connected": False, "bytes": 0, "sentences": 0, "first": None, "ended": None}
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.settimeout(3)
    t0 = time.time()
    try:
        s.connect((host, port))
    except ConnectionRefusedError:
        out["ended"] = "refused"
        return out
    except OSError as e:
        out["ended"] = "connect error: %s" % e
        return out
    out["connected"] = True
    out["local"] = "%s:%d" % s.getsockname()
    buf = b""
    s.settimeout(1)
    while time.time() - t0 < 15:
        try:
            chunk = s.recv(65536)
        except socket.timeout:
            continue
        except ConnectionResetError:
            out["ended"] = "reset by the computer"
            break
        if not chunk:
            out["ended"] = "closed by the computer"
            break
        buf += chunk
    else:
        out["ended"] = "still open after 15 s"
    s.close()
    lines = [l for l in buf.decode("ascii", "replace").splitlines() if l.startswith("$")]
    out.update({"bytes": len(buf), "sentences": len(lines), "first": lines[0] if lines else None,
                "seconds": round(time.time() - t0, 1)})
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--addr", required=True)
    ap.add_argument("--to", required=True)
    ap.add_argument("--port", type=int, default=10110)
    ap.add_argument("--seconds", type=float, required=True)
    ap.add_argument("--log", required=True)
    ap.add_argument("--ready-dir", required=True)
    ap.add_argument("--dev", default="ww796b")
    a = ap.parse_args()
    os.makedirs(a.ready_dir, exist_ok=True)
    f = open(a.log, "a")
    with open(os.path.join(a.ready_dir, "pid"), "w") as p:
        p.write("%d\n" % os.getpid())
    for _ in range(600):
        if os.path.exists(os.path.join(a.ready_dir, "link-moved")):
            break
        time.sleep(0.1)
    else:
        log(f, event="the veth end never came")
        return 2
    for cmd in (["ip", "link", "set", "lo", "up"], ["ip", "addr", "add", a.addr + "/24", "dev", a.dev],
                ["ip", "link", "set", a.dev, "up"]):
        subprocess.run(cmd, check=True)
    addrs = subprocess.run(["ip", "-brief", "addr"], capture_output=True, text=True).stdout
    log(f, event="ready", addresses=addrs.strip().splitlines())
    open(os.path.join(a.ready_dir, "far-ready"), "w").close()
    end = time.time() + a.seconds
    n = 0
    while time.time() < end:
        n += 1
        r = attempt(a.to, a.port)
        log(f, event="attempt", n=n, **r)
        time.sleep(2)
    return 0


if __name__ == "__main__":
    sys.exit(main())
