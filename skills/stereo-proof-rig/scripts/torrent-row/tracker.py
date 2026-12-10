#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Rows 679 and 680: a BitTorrent HTTP tracker (BEP 3 announce with BEP 23 compact peers) on 127.0.0.1:6969, inside the
# row's own container (no network), for the row's own torrent; every announce is logged as a line of JSON.
# Usage: tracker.py LOG
import json, socket, struct, sys, time
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlsplit

peers = {}
log = open(sys.argv[1], 'a', buffering=1)

def benc(x):
    if isinstance(x, int):
        return b'i%de' % x
    if isinstance(x, (bytes, str)):
        b = x.encode() if isinstance(x, str) else x
        return b'%d:%s' % (len(b), b)
    if isinstance(x, dict):
        return b'd' + b''.join(benc(k) + benc(x[k]) for k in sorted(x)) + b'e'
    raise TypeError(x)

class Announce(BaseHTTPRequestHandler):
    def do_GET(self):
        u = urlsplit(self.path)
        q = parse_qs(u.query.encode('latin-1'), keep_blank_values=True)
        ih = q.get(b'info_hash', [b''])[0]
        port = int(q.get(b'port', [b'0'])[0])
        pid = q.get(b'peer_id', [b''])[0]
        event = q.get(b'event', [b''])[0].decode('latin-1')
        left = q.get(b'left', [b''])[0].decode('latin-1')
        ip = self.client_address[0]
        swarm = peers.setdefault(ih, {})
        if event == 'stopped':
            swarm.pop(pid, None)
        else:
            swarm[pid] = (ip, port)
        others = [v for k, v in swarm.items() if k != pid]
        body = benc({'interval': 5, 'peers': b''.join(socket.inet_aton(a) + struct.pack('>H', p) for a, p in others)})
        log.write(json.dumps({'t': time.strftime('%H:%M:%S', time.gmtime()), 'path': u.path, 'info_hash': ih.hex(),
                              'peer': f'{ip}:{port}', 'event': event, 'left': left, 'peers_returned': len(others)}) + '\n')
        self.send_response(200)
        self.send_header('Content-Type', 'text/plain')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *a):
        pass

HTTPServer(('127.0.0.1', 6969), Announce).serve_forever()
