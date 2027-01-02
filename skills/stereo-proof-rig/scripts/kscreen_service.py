#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2027 Daniel Campos Ramos
# SPDX-License-Identifier: GPL-3.0-or-later
"""A stand-in for KScreen's screen service, org.kde.KScreen: one output, plus the keys you name.

Usage, inside a session bus of its own (dbus-run-session), before the client starts:
    kscreen_service.py [--ready FILE] [KEY=JSON ...]
    kscreen_service.py brightness=0.35 iccProfilePath='""'

It answers requestBackend, getConfig and getEdid as kscreen_backend_launcher does, and refuses setConfig,
so a client's reading of one key is tested without a screen that reports it.
"""
import json
import sys

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib


def variant(value):
    """JSON as the service sends it: every map a{sv}, every list av."""
    if isinstance(value, dict):
        return dbus.Dictionary({k: variant(v) for k, v in value.items()}, signature="sv", variant_level=1)
    if isinstance(value, list):
        return dbus.Array([variant(v) for v in value], signature="v", variant_level=1)
    if isinstance(value, bool):
        return dbus.Boolean(value, variant_level=1)
    if isinstance(value, int):
        return dbus.Int64(value, variant_level=1)
    if isinstance(value, float):
        return dbus.Double(value, variant_level=1)
    return dbus.String(value, variant_level=1)


def config(extra):
    size = {"width": 1280, "height": 800}
    output = {
        "id": 1, "name": "HDMI-A-1", "type": 6, "icon": "", "pos": {"x": 0, "y": 0}, "scale": 1, "size": size,
        "rotation": 1, "currentModeId": "1", "preferredModes": ["1"], "connected": True,
        "followPreferredMode": False, "enabled": True, "priority": 1, "clones": [], "sizeMM": size,
        "replicationSource": 0,
        "modes": [{"id": "1", "name": "1280x800@60", "size": size, "refreshRate": 60}],
    }
    output.update(extra)
    screen = {"id": 0, "currentSize": size, "maxSize": size, "minSize": size, "maxActiveOutputsCount": 1}
    return {"features": 255, "outputs": [output], "screen": screen,
            "tabletModeAvailable": False, "tabletModeEngaged": False}


class Loader(dbus.service.Object):
    @dbus.service.method("org.kde.KScreen", in_signature="sa{sv}", out_signature="b")
    def requestBackend(self, backend, arguments):
        return True


class Backend(dbus.service.Object):
    def __init__(self, bus, path, answer):
        super().__init__(bus, path)
        self.answer = answer

    @dbus.service.method("org.kde.kscreen.Backend", out_signature="a{sv}")
    def getConfig(self):
        return self.answer

    @dbus.service.method("org.kde.kscreen.Backend", in_signature="i", out_signature="ay")
    def getEdid(self, output):
        return dbus.ByteArray(b"")

    @dbus.service.method("org.kde.kscreen.Backend", in_signature="a{sv}", out_signature="a{sv}")
    def setConfig(self, wanted):
        raise dbus.DBusException("this stand-in only answers", name="org.kde.KScreen.StandIn")


def main(arguments):
    ready = None
    if arguments[:1] == ["--ready"]:
        ready, arguments = arguments[1], arguments[2:]
    extra = {}
    for argument in arguments:
        key, separator, value = argument.partition("=")
        if not separator:
            sys.exit(__doc__)
        extra[key] = json.loads(value)
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SessionBus()
    Loader(bus, "/")
    Backend(bus, "/backend", variant(config(extra)))
    name = dbus.service.BusName("org.kde.KScreen", bus, do_not_queue=True)
    if ready:
        open(ready, "w").close()
    GLib.MainLoop().run()
    return name


if __name__ == "__main__":
    main(sys.argv[1:])
