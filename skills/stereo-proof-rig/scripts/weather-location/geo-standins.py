#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Stand-ins for the location services a weather widget and GeoClue ask, served over HTTPS on 127.0.0.1:443.

No row asks the real services from a test machine: an IP location service answers with the network's own place, which
must never appear in a test. Each host name is mapped to 127.0.0.1 in the container's /etc/hosts, and every answer comes
from the row's configuration (a public place chosen for the test), never from a recording of a real lookup.

  ipwho.is                     GET /               the Advanced Weather Widget's IP tier (ipwho.is's JSON form)
  api.beacondb.net             POST /v1/geolocate  GeoClue's IP and Wi-Fi sources (the Ichnaea API, its default URL)
  nominatim.openstreetmap.org  GET /reverse        the reverse lookup of a place's name (Nominatim's jsonv2 form);
                                                   the nearest place of the table within its radius, else Nominatim's
                                                   own "Unable to geocode" answer

CONFIG is a JSON file:
  {"ipwho": {"lat": .., "lon": .., "city": .., "region": .., "country": .., "country_code": ..} or null (answers 503),
   "ichnaea": {"lat": .., "lon": .., "accuracy": 25000} or null (answers 404 with Ichnaea's notFound error),
   "nominatim": [{"lat": .., "lon": .., "radius_km": 30, "city": .., "state": .., "country": .., "country_code": ..}, ...],
   "nominatim_refuses": true (optional: every reverse lookup answered 403 "Access denied", as Nominatim answered once)}
Every request is logged as one JSON line: time, host, method, path, query, the body's keys (never its values) and status.
Usage: geo-standins.py CONFIG CERT KEY LOG READY_FILE
"""
import json
import math
import ssl
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

config_path, cert, key, log, ready = sys.argv[1:6]
CONFIG = json.load(open(config_path))


def distance_km(lat1, lon1, lat2, lon2):
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 6371.0088 * 2 * math.asin(math.sqrt(a))


def reverse(query):
    try:
        lat, lon = float(query["lat"]), float(query["lon"])
    except (KeyError, ValueError):
        return 400, {"error": {"code": 400, "message": "Parameter 'lat' and 'lon' are required."}}
    best = None
    for place in CONFIG.get("nominatim") or []:
        d = distance_km(lat, lon, place["lat"], place["lon"])
        if d <= place.get("radius_km", 30) and (best is None or d < best[0]):
            best = (d, place)
    if best is None:
        return 200, {"error": "Unable to geocode"}
    place = best[1]
    address = {k: place[k] for k in ("city", "town", "village", "suburb", "state", "country") if k in place}
    address["country_code"] = place.get("country_code", "")
    name = place.get("city") or place.get("town") or place.get("village") or ""
    return 200, {"place_id": 1, "licence": "stand-in for the test, not Nominatim data", "lat": str(place["lat"]),
                 "lon": str(place["lon"]), "name": name, "address": address,
                 "display_name": ", ".join(v for v in (name, place.get("state", ""), place.get("country", "")) if v)}


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):
        pass

    def answer(self, status, obj):
        body = json.dumps(obj).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
        return status

    def entry(self, method, extra):
        url = urlsplit(self.path)
        host = self.headers.get("Host", "").split(":")[0]
        record = {"t": round(time.time(), 3), "host": host, "method": method, "path": url.path,
                  "query": {k: v[0] for k, v in parse_qs(url.query).items()},
                  "agent": self.headers.get("User-Agent", "")}
        record.update(extra)
        return host, url, record

    def done(self, record, status):
        record["status"] = status
        with open(log, "a") as f:
            f.write(json.dumps(record) + "\n")

    def do_GET(self):
        host, url, record = self.entry("GET", {})
        status = 404
        if host == "ipwho.is" and url.path == "/":
            place = CONFIG.get("ipwho")
            if place:
                status = self.answer(200, {"ip": "192.0.2.1", "success": True, "type": "IPv4",
                                           "latitude": place["lat"], "longitude": place["lon"],
                                           "city": place.get("city", ""), "region": place.get("region", ""),
                                           "country": place.get("country", ""),
                                           "country_code": place.get("country_code", "")})
            else:
                status = self.answer(503, {"success": False, "message": "stand-in: service unavailable"})
        elif host == "nominatim.openstreetmap.org" and url.path == "/reverse" and CONFIG.get("nominatim_refuses"):
            # the answer Nominatim gave a widget's request in row 796's live row
            body = b"Access denied. See https://operations.osmfoundation.org/policies/nominatim/"
            self.send_response(403)
            self.send_header("Content-Type", "text/plain")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            status = 403
        elif host == "nominatim.openstreetmap.org" and url.path == "/reverse":
            code, obj = reverse(record["query"])
            status = self.answer(code, obj)
        else:
            status = self.answer(404, {})
        self.done(record, status)

    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0") or 0)
        raw = self.rfile.read(length) if length else b""
        try:
            keys = sorted(json.loads(raw or b"{}").keys())
        except ValueError:
            keys = ["(not JSON)"]
        host, url, record = self.entry("POST", {"body_keys": keys, "body_bytes": len(raw)})
        status = 404
        if host == "api.beacondb.net" and url.path == "/v1/geolocate":
            place = CONFIG.get("ichnaea")
            if place:
                status = self.answer(200, {"location": {"lat": place["lat"], "lng": place["lon"]},
                                           "accuracy": place.get("accuracy", 25000)})
            else:
                status = self.answer(404, {"error": {"errors": [{"domain": "geolocation", "reason": "notFound",
                                                                 "message": "Not found"}],
                                                     "code": 404, "message": "Not found"}})
        else:
            status = self.answer(404, {})
        self.done(record, status)


server = ThreadingHTTPServer(("127.0.0.1", 443), Handler)
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.load_cert_chain(cert, key)
server.socket = context.wrap_socket(server.socket, server_side=True)
Path(ready).touch()
server.serve_forever()
