#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# marionette.py: a minimal client of Gecko's Marionette protocol (TCP, "LENGTH:JSON" frames, commands as
# [0, id, "Name", params], answers as [1, id, error, result]), enough for a rig to read a page and the browser's
# chrome without a WebDriver binary. Row 1207.
import json, socket, time

class Marionette:
    def __init__(self, port=2828, host="127.0.0.1", timeout=60):
        t0 = time.time()
        while True:
            try:
                self.s = socket.create_connection((host, port), timeout=5)
                break
            except OSError:
                if time.time() - t0 > timeout:
                    raise
                time.sleep(0.5)
        self.s.settimeout(timeout)
        self.buf = b""
        self.id = 0
        self.hello = self._read()

    def _read(self):
        while b":" not in self.buf:
            chunk = self.s.recv(65536)
            if not chunk:
                raise ConnectionError("marionette closed")
            self.buf += chunk
        n, _, rest = self.buf.partition(b":")
        n = int(n)
        while len(rest) < n:
            chunk = self.s.recv(max(65536, n - len(rest)))
            if not chunk:
                raise ConnectionError("marionette closed")
            rest += chunk
        self.buf = rest[n:]
        return json.loads(rest[:n])

    def cmd(self, name, params=None):
        self.id += 1
        msg = json.dumps([0, self.id, name, params or {}]).encode()
        self.s.sendall(str(len(msg)).encode() + b":" + msg)
        while True:
            r = self._read()
            if isinstance(r, list) and len(r) == 4 and r[0] == 1 and r[1] == self.id:
                if r[2]:
                    raise RuntimeError("%s: %s" % (name, json.dumps(r[2])[:600]))
                return r[3]

    def session(self):
        return self.cmd("WebDriver:NewSession", {"capabilities": {"alwaysMatch": {"acceptInsecureCerts": False}}})

    def js(self, script, args=None, chrome=False, sandbox=None):
        self.cmd("Marionette:SetContext", {"value": "chrome" if chrome else "content"})
        p = {"script": script, "args": args or []}
        if sandbox:
            p["sandbox"] = sandbox
        r = self.cmd("WebDriver:ExecuteScript", p)
        return r.get("value") if isinstance(r, dict) else r

    def navigate(self, url):
        self.cmd("Marionette:SetContext", {"value": "content"})
        return self.cmd("WebDriver:Navigate", {"url": url})
