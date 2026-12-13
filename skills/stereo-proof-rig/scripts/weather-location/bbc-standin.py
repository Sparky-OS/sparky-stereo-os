#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""A recorded stand-in for the BBC's weather service, served over HTTPS on 127.0.0.1:443 inside the rig.

The answers are the BBC's own, recorded once for London (rec-*.json); every place asked for gets London's weather. Every request is
logged as one JSON line, with the coordinates a place search by position carried.
MODE: ok (recorded answers), empty (a place search by position finds nothing), fail (every request answers 503),
locatorfail (only the place search fails).
Usage: bbc-standin.py RECORDINGS_DIR CERT KEY LOG READY_FILE MODE
"""
import json
import ssl
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

rec, cert, key, log, ready, mode = sys.argv[1:7]
rec = Path(rec)


def recorded(name):
    return (rec / name).read_bytes()


ANSWERS = {
    "/en/observation/2643743": "rec-weather-broker-cdn.api.bbci.co.uk_en_observation_2643743.json",
    "/en/forecast/aggregated/2643743": "rec-weather-broker-cdn.api.bbci.co.uk_en_forecast_aggregated_2643743.json",
}
EMPTY = b'{"response":{"results":{"results":[],"totalResults":0}}}'


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def answer(self, status, body):
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        url = urlsplit(self.path)
        query = {k: v[0] for k, v in parse_qs(url.query).items()}
        entry = {"t": round(time.time(), 3), "host": self.headers.get("Host", ""), "path": url.path, "query": query,
                 "agent": self.headers.get("User-Agent", "")}
        status, body = 404, b"{}"
        if mode == "fail":
            status, body = 503, b"<html>Service Unavailable</html>"
        elif url.path == "/locator/locations":
            if "latitude" in query or "la" in query:
                if mode in ("empty",):
                    status, body = 200, EMPTY
                elif mode == "locatorfail":
                    status, body = 503, b"<html>Service Unavailable</html>"
                else:
                    status, body = 200, recorded("rec-open.live.bbc.co.uk_locator_locations_latitude_51.5074_longitude_-0.1278_format_json.json")
            elif query.get("auto") == "true":
                status, body = 200, recorded("rec-open.live.bbc.co.uk_locator_locations_s_London_format_json_auto_true.json")
            else:
                status, body = 200, recorded("rec-open.live.bbc.co.uk_locator_locations_s_London_format_json.json")
        elif url.path.startswith("/en/observation/"):
            # every place gets the recorded place's answers; the log keeps the place asked for
            status, body = 200, recorded(ANSWERS["/en/observation/2643743"])
        elif url.path.startswith("/en/forecast/aggregated/"):
            status, body = 200, recorded(ANSWERS["/en/forecast/aggregated/2643743"])
        entry["status"] = status
        with open(log, "a") as f:
            f.write(json.dumps(entry) + "\n")
        self.answer(status, body)


server = ThreadingHTTPServer(("127.0.0.1", 443), Handler)
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.load_cert_chain(cert, key)
server.socket = context.wrap_socket(server.socket, server_side=True)
Path(ready).touch()
server.serve_forever()
