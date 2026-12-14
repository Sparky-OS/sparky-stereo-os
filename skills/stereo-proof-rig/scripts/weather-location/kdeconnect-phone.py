#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""A stand-in phone for KDE Connect's geolocation plugin: a second KDE Connect device that pairs inside a rig and sends
the phone's location as the plugin's Android half does (kdeconnect-android merge request 529, Daniels Šatcs).

The LAN protocol, version 8, as KDE Connect 26.04 speaks it (core/backends/lan/lanlinkprovider.cpp):
  1. this device sends its identity packet by UDP to the computer's port 1716, from a non-loopback address (the computer
     ignores identities from a loopback address), naming the TCP port it listens on (1716 to 1764);
  2. the computer connects to that port, writes its identity in clear, and starts TLS as the server; this device is the
     TLS client and shows a self-signed certificate whose common name is its device ID (the computer refuses a link whose
     certificate names another ID);
  3. over TLS both send their identity again; then every packet is one JSON line: {"id", "type", "body"}.
Pairing is a person's act: a person on the computer asks (kdeconnect-cli --pair), the computer sends kdeconnect.pair with
"pair": true and a timestamp, and this device answers "pair": true when ACCEPT is set (the person on the phone accepting).
This device never asks for a pairing by itself.

The geolocation packets (GeolocationPlugin.kt, NmeaTools.kt of the Android branch):
  computer -> phone  kdeconnect.geolocation.request  {"enable": true|false}   start or stop sending
  phone -> computer  kdeconnect.geolocation.nmea     {"nmea": "<one NMEA 0183 sentence>"}
KIND=gnss: what Android's NMEA listener hands the plugin, GGA and RMC once a second from the plan (nmea-feed.py's
sentences, ending in CR LF; whether a real phone's sentences end so is for the bench); before the first, the last known
fix as the fake pair. KIND=network: a phone with coarse location only, NmeaTools.makeFakeNmeaMessages every 10 s: GGA with
quality 1, three satellites and the location's accuracy in metres written where HDOP goes, and RMC, ending in LF.

The plan is nmea-feed.py's (a fix, a straight move, no fix, a wrong checksum), on this device's clock from the first
"enable". Control: a file of commands, one per line, read as it grows: share-off (stop sending, the link stays: the
person turned sharing off on the phone), share-on, disconnect (close the link and stop announcing: the phone left the
network, the link closed), vanish (the phone is gone without closing the link: nothing more is sent), announce (announce
again), unpair, quit.
Every packet and every event is logged as one JSON line. Throwaway device ID and keys are made in STATE_DIR.

Usage: kdeconnect-phone.py --addr ADDR --to ADDR --port PORT --name NAME --state STATE_DIR --log LOG.jsonl
         --plan PLAN.json [--kind gnss|network] [--accuracy METRES] [--accept] [--share|--no-share] [--control FILE]
"""
import argparse
import importlib.util
import json
import os
import secrets
import socket
import ssl
import subprocess
import sys
import threading
import time
from datetime import datetime, timezone

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("nmea_feed", os.path.join(HERE, "nmea-feed.py"))
nmea_feed = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(nmea_feed)

UDP_PORT = 1716
INCOMING = ["kdeconnect.geolocation.request", "kdeconnect.ping"]
OUTGOING = ["kdeconnect.geolocation.nmea", "kdeconnect.ping"]


class Phone:
    def __init__(self, a):
        self.a = a
        self.log_file = open(a.log, "a", buffering=1)
        os.makedirs(a.state, exist_ok=True)
        id_path = os.path.join(a.state, "device-id")
        if not os.path.exists(id_path):
            with open(id_path, "w") as f:
                f.write(secrets.token_hex(16))
        self.device_id = open(id_path).read().strip()
        self.cert = os.path.join(a.state, "cert.pem")
        self.key = os.path.join(a.state, "key.pem")
        if not os.path.exists(self.cert):
            subprocess.run(["openssl", "req", "-x509", "-newkey", "ec", "-pkeyopt", "ec_paramgen_curve:prime256v1",
                            "-nodes", "-days", "30", "-subj", "/O=KDE/OU=KDE Connect/CN=" + self.device_id,
                            "-keyout", self.key, "-out", self.cert], check=True, capture_output=True)
        self.plan = json.load(open(a.plan))
        self.lock = threading.Lock()
        self.tls = None
        self.paired = False
        self.sharing = a.share
        self.requested = False
        self.t0 = None
        self.connected = threading.Event()
        self.announcing = True
        self.stop = False

    def log(self, event, **fields):
        fields.update({"t": round(time.time(), 3), "phone": self.a.name, "event": event})
        self.log_file.write(json.dumps(fields) + "\n")

    def identity(self):
        return {"id": int(time.time() * 1000), "type": "kdeconnect.identity",
                "body": {"deviceId": self.device_id, "deviceName": self.a.name, "deviceType": "phone",
                         "protocolVersion": 8, "incomingCapabilities": INCOMING, "outgoingCapabilities": OUTGOING,
                         "tcpPort": self.a.port}}

    def send(self, ptype, body):
        line = json.dumps({"id": int(time.time() * 1000), "type": ptype, "body": body}) + "\n"
        with self.lock:
            if not self.tls:
                return False
            try:
                self.tls.sendall(line.encode())
            except OSError as e:
                self.log("send failed", error=str(e))
                return False
        if ptype != "kdeconnect.geolocation.nmea":
            self.log("sent", type=ptype, body=body)
        return True

    def announce_loop(self):
        udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        udp.bind((self.a.addr, 0))
        while not self.stop:
            if self.announcing and not self.connected.is_set():
                udp.sendto((json.dumps(self.identity()) + "\n").encode(), (self.a.to, UDP_PORT))
                self.log("announced", to=self.a.to)
            time.sleep(5)

    def serve(self):
        srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        srv.bind((self.a.addr, self.a.port))
        srv.listen(4)
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
        ctx.check_hostname = False
        ctx.verify_mode = ssl.CERT_NONE
        ctx.load_cert_chain(self.cert, self.key)
        while not self.stop:
            conn, peer = srv.accept()
            if self.connected.is_set() or not self.announcing:
                conn.close()
                continue
            try:
                self.link(ctx, conn, peer)
            except (OSError, ValueError, ssl.SSLError) as e:
                self.log("link failed", error=str(e))
                self.drop()

    def readline(self, sock, buf):
        while b"\n" not in buf:
            chunk = sock.recv(65536)
            if not chunk:
                raise OSError("connection closed")
            buf += chunk
        line, rest = buf.split(b"\n", 1)
        return json.loads(line), rest

    def link(self, ctx, conn, peer):
        conn.settimeout(15)
        clear, buf = self.readline(conn, b"")
        self.log("computer identity in clear", deviceName=clear["body"].get("deviceName"), peer=peer[0])
        if buf:
            raise ValueError("bytes after the clear identity")
        tls = ctx.wrap_socket(conn, server_hostname=None)
        tls.sendall((json.dumps(self.identity()) + "\n").encode())
        secure, buf = self.readline(tls, b"")
        if secure["body"].get("deviceId") != clear["body"].get("deviceId"):
            raise ValueError("the computer's identity changed in the handshake")
        tls.settimeout(None)
        with self.lock:
            self.tls = tls
        self.connected.set()
        self.log("linked", tls=tls.version())
        threading.Thread(target=self.reader, args=(tls, buf), daemon=True).start()

    def reader(self, tls, buf):
        try:
            while True:
                packet, buf = self.readline(tls, buf)
                self.handle(packet)
        except (OSError, ValueError) as e:
            if self.tls is tls:
                self.log("link closed", reason=str(e))
                self.drop()

    def drop(self):
        with self.lock:
            if self.tls:
                # close() alone does not end the connection while the reader thread waits in recv() on it: no FIN
                # reaches the computer, which then keeps the device reachable (measured); shut it down first
                try:
                    self.tls.shutdown(socket.SHUT_RDWR)
                except OSError:
                    pass
                try:
                    self.tls.close()
                except OSError:
                    pass
            self.tls = None
        self.connected.clear()
        self.requested = False

    def handle(self, p):
        ptype, body = p.get("type"), p.get("body", {})
        self.log("received", type=ptype, body=body)
        if ptype == "kdeconnect.pair":
            if body.get("pair") and self.a.accept and not self.paired:
                self.paired = True
                self.send("kdeconnect.pair", {"pair": True})
                self.log("paired")
            elif not body.get("pair"):
                self.paired = False
                self.log("unpaired by the computer")
        elif ptype == "kdeconnect.geolocation.request":
            self.requested = bool(body.get("enable"))
            if self.requested and self.t0 is None:
                self.t0 = time.time()
                if self.sharing:
                    self.send_fake_pair(*self.place_now(), first=True)

    def place_now(self):
        elapsed = 0.0 if self.t0 is None else time.time() - self.t0
        index, step, t = nmea_feed.plan_at(self.plan, elapsed)
        lat, lon = nmea_feed.place_at(step, t)
        return index, step, lat, lon

    def send_nmea(self, sentence, index):
        if self.send("kdeconnect.geolocation.nmea", {"nmea": sentence}):
            self.log("nmea", step=index, sentence=sentence.strip())

    def send_fake_pair(self, index, step, lat, lon, first=False):
        # NmeaTools.makeFakeNmeaMessages: GGA (quality 1, 03 satellites, the accuracy where HDOP goes) and RMC, LF ended
        if lat is None or not step.get("fix", True):
            return
        now = datetime.now(timezone.utc)
        la = "%02d%07.4f,%s" % (int(abs(lat)), (abs(lat) - int(abs(lat))) * 60, "N" if lat >= 0 else "S")
        lo = "%03d%07.4f,%s" % (int(abs(lon)), (abs(lon) - int(abs(lon))) * 60, "E" if lon >= 0 else "W")
        rmc = ",".join(["GPRMC", now.strftime("%H%M%S"), "A", la, lo, "0.0", "0.0", now.strftime("%d%m%y"), "0.0,E"])
        gga = ",".join(["GPGGA", now.strftime("%H%M%S"), la, lo, "1", "03", repr(float(self.a.accuracy)),
                        "%.1f,M" % step.get("alt", 0.0), "0.0,M", "", ""])
        for body in (gga, rmc):
            self.send_nmea("$%s*%s\n" % (body, nmea_feed.checksum(body)), index)
        if first:
            self.log("last known fix sent")

    def sender(self):
        last_network = 0.0
        while not self.stop:
            time.sleep(1)
            if not (self.connected.is_set() and self.requested and self.sharing):
                continue
            index, step, lat, lon = self.place_now()
            if self.a.kind == "network":
                if time.time() - last_network >= 10:
                    last_network = time.time()
                    self.send_fake_pair(index, step, lat, lon)
                continue
            for sentence in nmea_feed.sentences(datetime.now(timezone.utc), step, lat, lon):
                self.send_nmea(sentence, index)

    def control(self):
        if not self.a.control:
            return
        seen = 0
        while not self.stop:
            time.sleep(0.5)
            try:
                lines = open(self.a.control).read().splitlines()
            except OSError:
                continue
            for cmd in lines[seen:]:
                cmd = cmd.strip()
                self.log("control", command=cmd)
                if cmd == "share-off":
                    self.sharing = False
                elif cmd == "share-on":
                    self.sharing = True
                elif cmd == "disconnect":
                    self.announcing = False
                    self.drop()
                elif cmd == "vanish":
                    # the phone leaves the network without closing anything: the link stays open, nothing more is sent
                    self.announcing = False
                    self.sharing = False
                elif cmd == "announce":
                    self.announcing = True
                elif cmd == "unpair":
                    self.send("kdeconnect.pair", {"pair": False})
                    self.paired = False
                elif cmd == "quit":
                    self.stop = True
                    self.drop()
            seen = len(lines)

    def run(self):
        for target in (self.serve, self.announce_loop, self.sender, self.control):
            threading.Thread(target=target, daemon=True).start()
        self.log("started", addr=self.a.addr, port=self.a.port, kind=self.a.kind)
        while not self.stop:
            time.sleep(0.5)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--addr", required=True)
    ap.add_argument("--to", required=True)
    ap.add_argument("--port", type=int, required=True)
    ap.add_argument("--name", required=True)
    ap.add_argument("--state", required=True)
    ap.add_argument("--log", required=True)
    ap.add_argument("--plan", required=True)
    ap.add_argument("--kind", choices=("gnss", "network"), default="gnss")
    ap.add_argument("--accuracy", type=float, default=25.0)
    ap.add_argument("--accept", action="store_true")
    ap.add_argument("--share", dest="share", action="store_true", default=True)
    ap.add_argument("--no-share", dest="share", action="store_false")
    ap.add_argument("--control")
    a = ap.parse_args()
    if not 1716 <= a.port <= 1764:
        sys.exit("kdeconnect-phone: KDE Connect accepts TCP ports 1716 to 1764 only")
    Phone(a).run()


if __name__ == "__main__":
    main()
