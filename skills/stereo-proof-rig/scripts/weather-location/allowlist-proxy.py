#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""An HTTPS proxy (CONNECT only) that lets a rig reach a short list of public services and nothing else.

For a row whose value is a public service's live answer for a public test place (Nominatim's reverse lookup of a
capital's coordinates), the rig container sits on an internal Docker network with no route out, and its programs use
this proxy (https_proxy). Only the hosts named are tunnelled, each at most once per MIN_INTERVAL seconds (Nominatim's
usage policy: an absolute maximum of one request per second); every other CONNECT is refused with 403. Each request is
logged as one JSON line: time, host, port, allowed or refused, and when the tunnel opened. The proxy reads nothing
inside the tunnel.

Usage: allowlist-proxy.py PORT LOG MIN_INTERVAL HOST [HOST ...]
"""
import json
import select
import socket
import sys
import threading
import time

port, log, min_interval = int(sys.argv[1]), sys.argv[2], float(sys.argv[3])
allowed = set(sys.argv[4:])
last_open = {}
lock = threading.Lock()


def record(entry):
    with lock:
        with open(log, "a") as f:
            f.write(json.dumps(entry) + "\n")


def pipe(a, b):
    socks = [a, b]
    try:
        while True:
            ready, _, _ = select.select(socks, [], [], 120)
            if not ready:
                return
            for s in ready:
                data = s.recv(65536)
                if not data:
                    return
                (b if s is a else a).sendall(data)
    except OSError:
        return


def handle(conn):
    try:
        head = b""
        while b"\r\n\r\n" not in head and len(head) < 8192:
            chunk = conn.recv(4096)
            if not chunk:
                return
            head += chunk
        line = head.split(b"\r\n", 1)[0].decode("latin-1")
        parts = line.split()
        entry = {"t": round(time.time(), 3), "request": line[:200]}
        if len(parts) < 2 or parts[0] != "CONNECT" or ":" not in parts[1]:
            entry["result"] = "refused (not CONNECT)"
            record(entry)
            conn.sendall(b"HTTP/1.1 405 Method Not Allowed\r\nContent-Length: 0\r\n\r\n")
            return
        host, port_s = parts[1].rsplit(":", 1)
        entry.update(host=host, port=port_s)
        if host not in allowed or port_s != "443":
            entry["result"] = "refused"
            record(entry)
            conn.sendall(b"HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n")
            return
        with lock:
            wait = last_open.get(host, 0) + min_interval - time.time()
            last_open[host] = max(time.time(), last_open.get(host, 0) + min_interval)
        if wait > 0:
            time.sleep(wait)
        upstream = socket.create_connection((host, 443), timeout=20)
        entry.update(result="allowed", opened=round(time.time(), 3))
        record(entry)
        conn.sendall(b"HTTP/1.1 200 Connection Established\r\n\r\n")
        pipe(conn, upstream)
        upstream.close()
    except OSError as e:
        record({"t": round(time.time(), 3), "error": str(e)})
    finally:
        conn.close()


server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.bind(("0.0.0.0", port))
server.listen(16)
while True:
    c, _ = server.accept()
    threading.Thread(target=handle, args=(c,), daemon=True).start()
