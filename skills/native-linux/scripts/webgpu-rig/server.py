#!/usr/bin/env python3
"""Row 820's local page server: serves PAGEDIR on 127.0.0.1:PORT (application/wasm for .wasm) and appends every
POST /result body to OUTDIR/results.jsonl as one line. Usage: server.py PAGEDIR OUTDIR PORT"""
import http.server
import json
import sys
from pathlib import Path

PAGES, OUT, PORT = Path(sys.argv[1]), Path(sys.argv[2]), int(sys.argv[3])


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm"}

    def __init__(self, *a, **k):
        super().__init__(*a, directory=str(PAGES), **k)

    def do_POST(self):
        if self.path != "/result":
            self.send_error(404)
            return
        n = int(self.headers.get("Content-Length", "0"))
        if n > 4 << 20:
            self.send_error(413)
            return
        body = self.rfile.read(n)
        try:
            item = json.loads(body)
        except ValueError:
            self.send_error(400)
            return
        with open(OUT / "results.jsonl", "a") as f:
            f.write(json.dumps(item) + "\n")
        self.send_response(204)
        self.end_headers()

    def log_message(self, fmt, *args):
        sys.stderr.write("%s\n" % (fmt % args))


http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
