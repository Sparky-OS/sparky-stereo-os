#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2027 Daniel Campos Ramos
# SPDX-License-Identifier: GPL-3.0-or-later
"""A stand-in for KScreen's screen service, org.kde.KScreen: one output, plus the keys you name.

Usage, inside a session bus of its own (dbus-run-session), before the client starts:
    kscreen_service.py [options] [KEY=JSON ...]
    kscreen_service.py brightness=0.35 iccProfilePath='""'

It answers requestBackend, getConfig and getEdid as kscreen_backend_launcher does, so a client's reading of one key is
tested without a screen that reports it, and refuses setConfig unless told otherwise. Each call is a line on stdout.
"""
import argparse
import json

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


def config(extra, outputs, carries):
    size = {"width": 1280, "height": 800}
    listed = []
    for number in range(1, outputs + 1):
        output = {
            "id": number, "name": f"HDMI-A-{number}", "type": 6, "icon": "", "pos": {"x": 1280 * (number - 1), "y": 0},
            "scale": 1, "size": size, "rotation": 1, "currentModeId": "1", "preferredModes": ["1"], "connected": True,
            "followPreferredMode": False, "enabled": True, "priority": number, "clones": [], "sizeMM": size,
            "replicationSource": 0,
            "modes": [{"id": "1", "name": "1280x800@60", "size": size, "refreshRate": 60}],
        }
        output.update(extra)
        listed.append(output)
    whole = {"width": 1280 * outputs, "height": 800}
    screen = {"id": 0, "currentSize": whole, "maxSize": whole, "minSize": size, "maxActiveOutputsCount": outputs}
    answer = {"features": 255, "outputs": listed, "screen": screen, "tabletModeAvailable": False, "tabletModeEngaged": False}
    if carries:
        answer["outputSettings"] = {str(output["id"]): {} for output in listed}
    return answer


class Service:
    """What both objects share: how a method ends."""

    def __init__(self, options):
        self.silent = options.silent
        self.delay = options.delay

    def end(self, method, answer, reply, error):
        print(method, flush=True)
        if method == self.silent:
            return
        call, value = (error, answer) if isinstance(answer, Exception) else (reply, answer)
        GLib.timeout_add(int(self.delay * 1000), lambda: call(value))


ASYNC = {"async_callbacks": ("reply", "error")}


class Loader(dbus.service.Object):
    def __init__(self, bus, path, service):
        super().__init__(bus, path)
        self.service = service

    @dbus.service.method("org.kde.KScreen", in_signature="sa{sv}", out_signature="b", **ASYNC)
    def requestBackend(self, backend, arguments, reply, error):
        self.service.end("requestBackend", True, reply, error)


class Backend(dbus.service.Object):
    def __init__(self, bus, path, service, answer, accepts):
        super().__init__(bus, path)
        self.service, self.answer, self.accepts = service, answer, accepts

    @dbus.service.method("org.kde.kscreen.Backend", out_signature="a{sv}", **ASYNC)
    def getConfig(self, reply, error):
        self.service.end("getConfig", self.answer, reply, error)

    @dbus.service.method("org.kde.kscreen.Backend", in_signature="i", out_signature="ay", **ASYNC)
    def getEdid(self, output, reply, error):
        self.service.end("getEdid", dbus.ByteArray(b""), reply, error)

    @dbus.service.method("org.kde.kscreen.Backend", in_signature="a{sv}", out_signature="a{sv}", **ASYNC)
    def setConfig(self, wanted, reply, error):
        refusal = dbus.DBusException("this stand-in only answers", name="org.kde.KScreen.StandIn")
        self.service.end("setConfig", wanted if self.accepts else refusal, reply, error)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--ready", help="a file made when the service has its name")
    parser.add_argument("--outputs", type=int, default=1)
    parser.add_argument("--carries", action="store_true", help="the answer holds outputSettings, as from libkscreen +stereo3d16 on")
    parser.add_argument("--accept", action="store_true", help="setConfig answers with the configuration it was given")
    parser.add_argument("--silent", metavar="METHOD", help="never answer this method")
    parser.add_argument("--delay", type=float, default=0, metavar="SECONDS", help="before each answer")
    parser.add_argument("keys", nargs="*", metavar="KEY=JSON")
    options = parser.parse_args()
    extra = {}
    for argument in options.keys:
        key, separator, value = argument.partition("=")
        if not separator:
            parser.error(f"{argument}: KEY=JSON")
        extra[key] = json.loads(value)
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SessionBus()
    service = Service(options)
    Loader(bus, "/", service)
    Backend(bus, "/backend", service, variant(config(extra, options.outputs, options.carries)), options.accept)
    name = dbus.service.BusName("org.kde.KScreen", bus, do_not_queue=True)
    if options.ready:
        open(options.ready, "w").close()
    GLib.MainLoop().run()
    return name


if __name__ == "__main__":
    main()
