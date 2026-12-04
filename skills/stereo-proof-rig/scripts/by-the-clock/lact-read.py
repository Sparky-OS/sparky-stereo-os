#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Daniel Ramos (Capitain Jack)
# SPDX-License-Identifier: GPL-2.0-or-later
"""lact-read.py: what LACT's daemon answers on its socket (/run/lactd.sock, docs/API.md), written apart from the entry's C++:
the devices, each one's temperature, fan and power against its limit, and the profiles. JSON on stdout; an account outside the
socket's group gets {"error": "..."} and exit 1."""
import json
import socket
import sys


def ask(sock, command, args=None):
    request = {"command": command}
    if args is not None:
        request["args"] = args
    sock.sendall((json.dumps(request) + "\n").encode())
    data = b""
    while not data.endswith(b"\n"):
        data += sock.recv(65536)
    return json.loads(data)


try:
    s = socket.socket(socket.AF_UNIX)
    s.connect("/run/lactd.sock")
except OSError as error:
    print(json.dumps({"error": str(error)}))
    sys.exit(1)
devices = ask(s, "list_devices")["data"]
out = {"devices": []}
for d in devices:
    st = ask(s, "device_stats", {"id": d["id"]})["data"]
    temps = {k: v.get("current") for k, v in (st.get("temps") or {}).items()}
    power = st.get("power") or {}
    fan = st.get("fan") or {}
    out["devices"].append({"id": d["id"], "name": d.get("name"), "temps": temps, "power_current": power.get("current"),
                           "power_average": power.get("average"), "power_cap": power.get("cap_current"),
                           "fan_pwm": fan.get("pwm_current"), "fan_rpm": fan.get("speed_current")})
profiles = ask(s, "list_profiles", {"include_state": False})["data"]
out["profiles"] = list(profiles["profiles"])
out["current_profile"] = profiles["current_profile"]
out["auto_switch"] = profiles["auto_switch"]
print(json.dumps(out, ensure_ascii=False))
