#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Daniel Ramos (Capitain Jack)
# SPDX-License-Identifier: GPL-2.0-or-later
"""effect-device.py [--port 6743] [--devices strip,fan,ram,logo] [--start DEV=MODE[:RRGGBB],...] [--log FILE] [--forward PORT]
                 [--answer-settings-when PATH]

Lights that run effects, for the rig of queue row 602: a small OpenRGB SDK server (protocol 4) that serves devices whose modes
are what OpenRGB's own drivers declare, so that the real OpenRGB of the login joins it as a client (OpenRGB.json "Client"
"clients") and, with "Server" "all_controllers" true, serves the same devices on its own SDK port (ResourceManager.cpp,
UpdateDeviceList). OpenRGB's own debug devices carry only Direct (RGBController_Debug.cpp, the constructor), so they cannot
show an effect. Profiles, "Load Profile on Open", "Lights Off" and the window stay OpenRGB's own; only the hardware is made up.

Devices (each one zone, linear):
  strip  "Effect Strip", LED strip, 8 LEDs: Direct (per-LED colours), Rainbow (no colours), Breathing (one colour of its own),
         Off (no colours)
  fan    "Effect Fan", cooler, 4 LEDs: Static (one colour of its own), Rainbow, Off; no Direct, so OpenRGB's custom mode
         (RGBController::SetCustomMode: Direct, then Custom, then Static) is Static
  ram    "Effect RAM", DRAM, 5 LEDs: Rainbow and Off only, no mode OpenRGB can set to a colour
  logo   "Effect Logo", accessory, 3 LEDs: Rainbow and Spectrum Cycle only, neither a colour nor an off mode: nothing can turn
         it off through OpenRGB
Each starts in Rainbow with every per-LED colour black, as the station's saved profile holds a device; --start changes that.
The state lives as long as this process, across logins, as a real device keeps its last mode while OpenRGB restarts.
--forward PORT: no devices of its own; every connection is passed on to OpenRGB's own server at 127.0.0.1:PORT (OpenRGB
started with --server-port PORT) and its answers back, except a client's settings requests (250 get, 252 modify, 254 save),
which are logged and never answered. On OpenRGB's usual port this stands for a server that does not let a client read or
change its settings, in front of the real OpenRGB with the fixture's lights and profiles (the Lights entry's "could not be
read" case, and an act after it). --answer-settings-when PATH: settings requests are passed on too once PATH exists (a later
login of the same case, where OpenRGB's server answers them: the read owed from the first login is made then).
Every request is logged with the device's state after it. Layout: OpenRGB 1.0, RGBController::GetDeviceDescriptionData and
NetworkServer.cpp; mode flags and colour modes from RGBController/RGBControllerInterface.h."""
import json
import os
import socket
import struct
import sys
import threading
import time

PROTOCOL = 4
# RGBControllerInterface.h: mode flags and colour modes
HAS_SPEED, HAS_DIRECTION_LR, HAS_PER_LED_COLOR, HAS_MODE_SPECIFIC_COLOR = 1 << 0, 1 << 1, 1 << 5, 1 << 6
COLORS_NONE, COLORS_PER_LED, COLORS_MODE_SPECIFIC = 0, 1, 2
TYPES = {"strip": 4, "fan": 3, "ram": 1, "logo": 17}  # DEVICE_TYPE_LEDSTRIP, _COOLER, _DRAM, _ACCESSORY (RGBControllerInterface.h 182-205)


def mode(name, flags, color_mode, colors=()):
    n = len(colors)
    return {"name": name, "value": 0, "flags": flags, "speed_min": 1 if flags & HAS_SPEED else 0,
            "speed_max": 5 if flags & HAS_SPEED else 0, "brightness_min": 0, "brightness_max": 0,
            "colors_min": n, "colors_max": n, "speed": 3 if flags & HAS_SPEED else 0, "brightness": 0, "direction": 0,
            "color_mode": color_mode, "colors": list(colors)}


def make(kind):
    if kind == "strip":
        modes = [mode("Direct", HAS_PER_LED_COLOR, COLORS_PER_LED), mode("Rainbow", HAS_SPEED | HAS_DIRECTION_LR, COLORS_NONE),
                 mode("Breathing", HAS_SPEED | HAS_MODE_SPECIFIC_COLOR, COLORS_MODE_SPECIFIC, [0x000000FF]),
                 mode("Off", 0, COLORS_NONE)]
        name, leds = "Effect Strip", 8
    elif kind == "fan":
        modes = [mode("Static", HAS_MODE_SPECIFIC_COLOR, COLORS_MODE_SPECIFIC, [0x0000FF00]),
                 mode("Rainbow", HAS_SPEED, COLORS_NONE), mode("Off", 0, COLORS_NONE)]
        name, leds = "Effect Fan", 4
    elif kind == "ram":
        modes = [mode("Rainbow", HAS_SPEED, COLORS_NONE), mode("Off", 0, COLORS_NONE)]
        name, leds = "Effect RAM", 5
    else:
        modes = [mode("Rainbow", HAS_SPEED, COLORS_NONE), mode("Spectrum Cycle", HAS_SPEED, COLORS_NONE)]
        name, leds = "Effect Logo", 3
    active = [m["name"] for m in modes].index("Rainbow")
    return {"kind": kind, "type": TYPES[kind], "name": name, "modes": modes, "active": active, "leds": leds,
            "colors": [0] * leds}


def s16(text):
    b = text.encode() + b"\0"
    return struct.pack("<H", len(b)) + b


def describe(d):
    out = struct.pack("<i", d["type"]) + s16(d["name"]) + s16("Proof rig") + s16("A made-up device for the rig of queue row 602")
    out += s16("1") + s16("") + s16("effect-device.py " + d["kind"])
    out += struct.pack("<Hi", len(d["modes"]), d["active"])
    for m in d["modes"]:
        out += mode_bytes(m)
    out += struct.pack("<H", 1) + s16(d["name"].split()[-1]) + struct.pack("<iIII", 1, d["leds"], d["leds"], d["leds"])
    out += struct.pack("<H", 0) + struct.pack("<H", 0)  # no matrix map; no segments (protocol 4)
    out += struct.pack("<H", d["leds"])
    for i in range(d["leds"]):
        out += s16("LED %d" % (i + 1)) + struct.pack("<I", i)
    out += struct.pack("<H", d["leds"]) + b"".join(struct.pack("<I", c) for c in d["colors"])
    return struct.pack("<I", 4 + len(out)) + out


def mode_bytes(m):
    out = s16(m["name"]) + struct.pack("<iIIIIIIIIIII", m["value"], m["flags"], m["speed_min"], m["speed_max"],
                                       m["brightness_min"], m["brightness_max"], m["colors_min"], m["colors_max"], m["speed"],
                                       m["brightness"], m["direction"], m["color_mode"])
    return out + struct.pack("<H", len(m["colors"])) + b"".join(struct.pack("<I", c) for c in m["colors"])


def read_mode(b, p):
    n = struct.unpack_from("<H", b, p)[0]
    name = b[p + 2:p + 2 + n].split(b"\0")[0].decode()
    p += 2 + n
    f = struct.unpack_from("<iIIIIIIIIIII", b, p)
    p += 48
    k = struct.unpack_from("<H", b, p)[0]
    p += 2
    colors = list(struct.unpack_from("<%dI" % k, b, p))
    keys = ("value", "flags", "speed_min", "speed_max", "brightness_min", "brightness_max", "colors_min", "colors_max", "speed",
            "brightness", "direction", "color_mode")
    m = dict(zip(keys, f))
    m["name"], m["colors"] = name, colors
    return m


def packets(conn):
    # each SDK packet a client sends: (device, packet id, the packet whole, its body)
    buf = b""
    while True:
        while len(buf) < 16:
            data = conn.recv(65536)
            if not data:
                return
            buf += data
        magic, dev, pid, size = struct.unpack_from("<4sIII", buf)
        if magic != b"ORGB":
            return
        while len(buf) < 16 + size:
            data = conn.recv(65536)
            if not data:
                return
            buf += data
        raw, buf = buf[:16 + size], buf[16 + size:]
        yield dev, pid, raw, raw[16:]


class Server:
    def __init__(self, port, devices, log, forward=0, answer_when=""):
        self.port, self.devices, self.log, self.forward, self.answer_when = port, devices, log, forward, answer_when
        self.lock = threading.Lock()

    def note(self, what, d=None):
        line = {"t": round(time.time(), 3), "what": what}
        if d is not None:
            line.update(device=d["name"], mode=d["modes"][d["active"]]["name"],
                        color_mode=d["modes"][d["active"]]["color_mode"], first="%06x" % d["colors"][0] if d["colors"] else None,
                        mode_colors=["%06x" % c for c in d["modes"][d["active"]]["colors"]])
        with open(self.log, "a") as f:
            f.write(json.dumps(line) + "\n")

    def custom_mode(self, d):
        # RGBController::SetCustomMode: the first of Direct, Custom, Static whose colours are per LED or the mode's own
        for wanted in ("Direct", "Custom", "Static"):
            for i, m in enumerate(d["modes"]):
                if m["name"] == wanted and m["color_mode"] in (COLORS_PER_LED, COLORS_MODE_SPECIFIC):
                    d["active"] = i
                    return

    def handle(self, conn):
        name = "?"
        for dev, pid, raw, body in packets(conn):
            reply = None
            with self.lock:
                d = self.devices[dev] if dev < len(self.devices) else None
                if pid == 40:
                    reply = struct.pack("<I", PROTOCOL)
                elif pid == 50:
                    name = body.split(b"\0")[0].decode(errors="replace")
                    self.note("client " + name)
                elif pid == 0:
                    reply = struct.pack("<I", len(self.devices))
                elif pid == 150:  # the profile list: data_size, count; profiles are OpenRGB's, this server has none
                    reply = struct.pack("<IH", 6, 0)
                elif pid == 1 and d:
                    reply = describe(d)
                elif pid == 1050 and d:  # UpdateLEDs: data_size, count, colours
                    n = struct.unpack_from("<H", body, 4)[0]
                    d["colors"] = list(struct.unpack_from("<%dI" % n, body, 6))[:d["leds"]]
                    self.note("update-leds", d)
                elif pid == 1051 and d:  # UpdateZoneLEDs: data_size, zone, count, colours (one zone here)
                    n = struct.unpack_from("<H", body, 8)[0]
                    d["colors"] = list(struct.unpack_from("<%dI" % n, body, 10))[:d["leds"]]
                    self.note("update-zone-leds", d)
                elif pid == 1052 and d:  # UpdateSingleLED: index, colour
                    i, c = struct.unpack_from("<iI", body)
                    if 0 <= i < d["leds"]:
                        d["colors"][i] = c
                    self.note("update-single-led", d)
                elif pid == 1100 and d:
                    self.custom_mode(d)
                    self.note("set-custom-mode", d)
                elif pid in (1101, 1102) and d:  # UpdateMode, SaveMode: data_size, index, the mode
                    i = struct.unpack_from("<i", body, 4)[0]
                    if 0 <= i < len(d["modes"]):
                        m = read_mode(body, 8)
                        kept = d["modes"][i]
                        for key in ("speed", "brightness", "direction", "color_mode", "colors"):
                            kept[key] = m[key]
                        d["active"] = i
                    self.note("update-mode" if pid == 1101 else "save-mode", d)
                else:
                    self.note("ignored packet %d from %s" % (pid, name))
            if reply is not None:
                conn.sendall(b"ORGB" + struct.pack("<III", dev, pid, len(reply)) + reply)

    def serve(self):
        s = socket.socket()
        s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        s.bind(("127.0.0.1", self.port))
        s.listen(8)
        self.note("listening on %d" % self.port)
        for d in self.devices:
            self.note("start", d)
        while True:
            conn, _ = s.accept()
            threading.Thread(target=self.serve_one, args=(conn,), daemon=True).start()

    def pass_on(self, conn):
        # one client's connection passed on to OpenRGB's own server, its settings requests held back
        up = socket.create_connection(("127.0.0.1", self.forward))

        def back():
            try:
                while True:
                    data = up.recv(65536)
                    if not data:
                        break
                    conn.sendall(data)
            except OSError:
                pass
            finally:
                try:
                    conn.shutdown(socket.SHUT_RDWR)
                except OSError:
                    pass

        threading.Thread(target=back, daemon=True).start()
        name = "?"
        try:
            for dev, pid, raw, body in packets(conn):
                if pid == 50:
                    name = body.split(b"\0")[0].decode(errors="replace")
                    self.note("client " + name)
                if pid in (250, 252, 254):
                    if not (self.answer_when and os.path.exists(self.answer_when)):
                        self.note("held settings request %d from %s" % (pid, name))
                        continue
                    self.note("passed settings request %d from %s" % (pid, name))
                up.sendall(raw)
        finally:
            up.close()

    def serve_one(self, conn):
        try:
            self.pass_on(conn) if self.forward else self.handle(conn)
        except (OSError, struct.error) as e:
            self.note("connection ended: %s" % e)
        finally:
            conn.close()


def main():
    args = sys.argv[1:]
    port, kinds, start, log, forward, answer_when = 6743, ["strip", "fan"], {}, "/tmp/effect-device.jsonl", 0, ""
    while args:
        if args[0] == "--port":
            port = int(args[1])
        elif args[0] == "--devices":
            kinds = args[1].split(",")
        elif args[0] == "--start":
            for item in args[1].split(","):
                dev, _, spec = item.partition("=")
                start[dev] = spec
        elif args[0] == "--log":
            log = args[1]
        elif args[0] == "--forward":
            forward = int(args[1])
        elif args[0] == "--answer-settings-when":
            answer_when = args[1]
        else:
            sys.exit(__doc__)
        args = args[2:]
    devices = [] if forward else [make(k) for k in kinds]
    for d in devices:
        spec = start.get(d["kind"])
        if spec:
            name, _, rgb = spec.partition(":")
            d["active"] = [m["name"] for m in d["modes"]].index(name)
            if rgb:
                v = int(rgb, 16)
                c = (v >> 16) | (v & 0xFF00) | ((v & 0xFF) << 16)  # RGBColor is 0x00BBGGRR
                m = d["modes"][d["active"]]
                if m["color_mode"] == COLORS_PER_LED:
                    d["colors"] = [c] * d["leds"]
                elif m["color_mode"] == COLORS_MODE_SPECIFIC:
                    m["colors"] = [c] * len(m["colors"])
    Server(port, devices, log, forward, answer_when).serve()


if __name__ == "__main__":
    main()
