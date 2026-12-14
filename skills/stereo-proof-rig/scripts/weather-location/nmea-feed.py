#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""A stand-in GPS receiver: NMEA 0183 GGA and RMC sentences for a known place, once a second, with correct checksums.

It serves the sentences the way each consumer reads them:
  unix:PATH        a Unix socket server; GeoClue's [network-nmea] nmea-socket=PATH connects to it as a client
  tcp:HOST:PORT    a TCP server; GeoClue's network NMEA source (found through Avahi, _nmea-0183._tcp) and Qt
                   Positioning's nmea plugin (nmea.source=socket://HOST:PORT) connect to it
  file:PATH        the whole plan written at once, one second per GGA and RMC pair, for Qt Positioning's nmea plugin
                   in its file (simulation) mode
Every connected client gets the same sentence at the same second; the plan runs on the feeder's own clock from its start,
so a client that connects late gets the plan's current step, as a receiver that was already on.

The plan is a JSON list of steps, each lasting "seconds":
  {"seconds": 30, "lat": 48.8049, "lon": 2.1204, "alt": 130, "hdop": 0.9}      a fix at a place
  {"seconds": 60, "lat": ..., "lon": ..., "to": {"lat": ..., "lon": ...}}       moving in a straight line to "to"
  {"seconds": 20, "fix": false}                                                  no fix: GGA quality 0, RMC status V
  {"seconds": 20, "lat": ..., "lon": ..., "badsum": true}                        sentences whose checksum is wrong
After the last step the last place is repeated until the feeder is stopped.
Each sentence sent is logged as one JSON line (time, the sentence, its kind, the step), so a row can say what was sent when.

Usage: nmea-feed.py LISTEN PLAN.json LOG.jsonl [READY_FILE]
"""
import json
import math
import os
import socket
import sys
import threading
import time
from datetime import datetime, timezone


def checksum(body):
    value = 0
    for ch in body.encode("ascii"):
        value ^= ch
    return "%02X" % value


def coordinate(value, is_lat):
    hemi = ("N" if value >= 0 else "S") if is_lat else ("E" if value >= 0 else "W")
    value = abs(value)
    degrees = int(value)
    minutes = (value - degrees) * 60.0
    if is_lat:
        return "%02d%09.6f" % (degrees, minutes), hemi
    return "%03d%09.6f" % (degrees, minutes), hemi


def sentences(now, step, lat, lon):
    hms = now.strftime("%H%M%S") + ".00"
    dmy = now.strftime("%d%m%y")
    fix = step.get("fix", True)
    if fix:
        la, ns = coordinate(lat, True)
        lo, ew = coordinate(lon, False)
        alt = "%.1f" % step.get("alt", 0.0)
        hdop = "%.1f" % step.get("hdop", 0.9)
        gga = "GPGGA,%s,%s,%s,%s,%s,1,%02d,%s,%s,M,0.0,M,," % (hms, la, ns, lo, ew, step.get("sats", 9), hdop, alt)
        speed = "%.2f" % step.get("_knots", 0.0)
        course = "%.1f" % step.get("_course", 0.0)
        rmc = "GPRMC,%s,A,%s,%s,%s,%s,%s,%s,%s,,,A" % (hms, la, ns, lo, ew, speed, course, dmy)
    else:
        gga = "GPGGA,%s,,,,,0,00,99.9,,M,,M,," % hms
        rmc = "GPRMC,%s,V,,,,,,,%s,,,N" % (hms, dmy)
    out = []
    for body in (gga, rmc):
        sum_ = checksum(body)
        if step.get("badsum"):
            sum_ = "%02X" % (int(sum_, 16) ^ 0x5A)
        out.append("$%s*%s\r\n" % (body, sum_))
    return out


def place_at(step, t):
    if "to" not in step:
        return step.get("lat"), step.get("lon")
    f = min(max(t / float(step["seconds"]), 0.0), 1.0)
    lat = step["lat"] + (step["to"]["lat"] - step["lat"]) * f
    lon = step["lon"] + (step["to"]["lon"] - step["lon"]) * f
    # speed and course over ground of the straight line, for RMC
    dlat = (step["to"]["lat"] - step["lat"]) * 111320.0
    dlon = (step["to"]["lon"] - step["lon"]) * 111320.0 * math.cos(math.radians(step["lat"]))
    step["_knots"] = math.hypot(dlat, dlon) / float(step["seconds"]) / 0.514444
    step["_course"] = (math.degrees(math.atan2(dlon, dlat)) + 360.0) % 360.0
    return lat, lon


def plan_at(plan, elapsed):
    start = 0.0
    for index, step in enumerate(plan):
        if elapsed < start + step["seconds"]:
            return index, step, elapsed - start
        start += step["seconds"]
    last = dict(plan[-1])
    if "to" in last:
        last = dict(last, lat=last["to"]["lat"], lon=last["to"]["lon"])
        last.pop("to")
    return len(plan) - 1, last, 0.0


class Feeder:
    def __init__(self, plan, log):
        self.plan = plan
        self.log = open(log, "a", buffering=1)
        self.clients = []
        self.lock = threading.Lock()
        self.t0 = time.time()

    def add(self, conn):
        with self.lock:
            self.clients.append(conn)
        self.log.write(json.dumps({"t": round(time.time(), 3), "event": "client connected"}) + "\n")

    def tick(self, now_epoch):
        index, step, t = plan_at(self.plan, now_epoch - self.t0)
        lat, lon = place_at(step, t)
        now = datetime.fromtimestamp(now_epoch, timezone.utc)
        lines = sentences(now, step, lat, lon)
        with self.lock:
            alive = []
            for conn in self.clients:
                try:
                    conn.sendall("".join(lines).encode("ascii"))
                    alive.append(conn)
                except OSError:
                    self.log.write(json.dumps({"t": round(now_epoch, 3), "event": "client gone"}) + "\n")
            self.clients = alive
            count = len(alive)
        for line in lines:
            self.log.write(json.dumps({"t": round(now_epoch, 3), "step": index, "clients": count,
                                       "lat": None if lat is None else round(lat, 7),
                                       "lon": None if lon is None else round(lon, 7),
                                       "sentence": line.strip()}) + "\n")

    def run(self):
        while True:
            now = time.time()
            self.tick(now)
            time.sleep(max(0.0, 1.0 - (time.time() - now)))


def serve(listener, feeder):
    while True:
        conn, _ = listener.accept()
        feeder.add(conn)


def main():
    listen, plan_path, log = sys.argv[1:4]
    ready = sys.argv[4] if len(sys.argv) > 4 else ""
    plan = json.load(open(plan_path))
    if not isinstance(plan, list) or not plan:
        sys.exit("nmea-feed: the plan must be a non-empty JSON list of steps")
    for step in plan:
        if not isinstance(step, dict) or not isinstance(step.get("seconds"), (int, float)) or step["seconds"] <= 0:
            sys.exit("nmea-feed: every step needs a positive 'seconds'")
        if step.get("fix", True) and not all(isinstance(step.get(k), (int, float)) for k in ("lat", "lon")):
            sys.exit("nmea-feed: a step with a fix needs 'lat' and 'lon'")
    feeder = Feeder(plan, log)
    if listen.startswith("file:"):
        path = listen[5:]
        total = int(sum(step["seconds"] for step in plan))
        with open(path, "w", newline="") as f:
            for second in range(total):
                index, step, t = plan_at(plan, second)
                lat, lon = place_at(step, t)
                f.writelines(sentences(datetime.fromtimestamp(feeder.t0 + second, timezone.utc), step, lat, lon))
        if ready:
            open(ready, "w").close()
        return
    if listen.startswith("unix:"):
        path = listen[5:]
        if os.path.exists(path):
            os.unlink(path)
        listener = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        listener.bind(path)
        os.chmod(path, 0o666)
    elif listen.startswith("tcp:"):
        host, port = listen[4:].rsplit(":", 1)
        listener = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        listener.bind((host, int(port)))
    else:
        sys.exit("nmea-feed: LISTEN is unix:PATH, tcp:HOST:PORT or file:PATH")
    listener.listen(8)
    threading.Thread(target=serve, args=(listener, feeder), daemon=True).start()
    if ready:
        open(ready, "w").close()
    feeder.run()


if __name__ == "__main__":
    main()
