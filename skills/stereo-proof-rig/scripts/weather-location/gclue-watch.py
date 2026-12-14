#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""A small GeoClue 2 client: every position GeoClue hands out, with its accuracy, as one JSON line.

It does what an application does over GeoClue's D-Bus API (org.freedesktop.GeoClue2): Manager.CreateClient, the client's
DesktopId, RequestedAccuracyLevel and optional DistanceThreshold and TimeThreshold, Start, then every LocationUpdated
with the new location object's Latitude, Longitude, Accuracy, Altitude, Speed, Heading, Description and Timestamp, until
SECONDS have passed; then Stop. A refused Start or CreateClient is printed as an "error" line with D-Bus's own message.

Usage: gclue-watch.py SECONDS [--desktop-id ID] [--level N] [--time-threshold S] [--distance-threshold M]
  --level: GClueAccuracyLevel, 0 none, 1 country, 4 city, 5 neighbourhood, 6 street, 8 exact (default 8)
"""
import argparse
import json
import sys
import time

from gi.repository import Gio, GLib

BUS = "org.freedesktop.GeoClue2"
t0 = time.time()


def out(kind, **fields):
    fields.update({"t": round(time.time(), 3), "since_start_s": round(time.time() - t0, 3), "kind": kind})
    print(json.dumps(fields), flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("seconds", type=float)
    ap.add_argument("--desktop-id", default="geoclue-demo-agent")
    ap.add_argument("--level", type=int, default=8)
    ap.add_argument("--time-threshold", type=int, default=0)
    ap.add_argument("--distance-threshold", type=int, default=0)
    args = ap.parse_args()
    bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
    loop = GLib.MainLoop()

    def call(path, iface, method, params, reply):
        return bus.call_sync(BUS, path, iface, method, params, reply, Gio.DBusCallFlags.NONE, 30000, None)

    try:
        manager_props = call("/org/freedesktop/GeoClue2/Manager", "org.freedesktop.DBus.Properties", "GetAll",
                             GLib.Variant("(s)", ("org.freedesktop.GeoClue2.Manager",)), GLib.VariantType("(a{sv})"))
        out("manager", properties={k: v for k, v in manager_props.unpack()[0].items()})
        client = call("/org/freedesktop/GeoClue2/Manager", "org.freedesktop.GeoClue2.Manager", "CreateClient", None,
                      GLib.VariantType("(o)")).unpack()[0]
    except GLib.Error as e:
        out("error", step="CreateClient", message=e.message)
        return 2
    out("client", path=client, desktop_id=args.desktop_id, level=args.level)

    def setp(name, variant):
        call(client, "org.freedesktop.DBus.Properties", "Set",
             GLib.Variant("(ssv)", ("org.freedesktop.GeoClue2.Client", name, variant)), None)

    def location_props(path):
        props = call(path, "org.freedesktop.DBus.Properties", "GetAll",
                     GLib.Variant("(s)", ("org.freedesktop.GeoClue2.Location",)), GLib.VariantType("(a{sv})"))
        return props.unpack()[0]

    def on_signal(_conn, _sender, _path, _iface, signal, params):
        if signal != "LocationUpdated":
            return
        old, new = params.unpack()
        p = location_props(new)
        ts = p.get("Timestamp", (0, 0))
        out("location", path=new, latitude=p.get("Latitude"), longitude=p.get("Longitude"),
            accuracy_m=p.get("Accuracy"), altitude_m=p.get("Altitude"), speed_mps=p.get("Speed"),
            heading_deg=p.get("Heading"), description=p.get("Description"),
            timestamp=ts[0] + ts[1] / 1e6 if ts and ts[0] else None)

    bus.signal_subscribe(BUS, "org.freedesktop.GeoClue2.Client", "LocationUpdated", client, None,
                         Gio.DBusSignalFlags.NONE, on_signal)
    try:
        setp("DesktopId", GLib.Variant("s", args.desktop_id))
        setp("RequestedAccuracyLevel", GLib.Variant("u", args.level))
        if args.time_threshold:
            setp("TimeThreshold", GLib.Variant("u", args.time_threshold))
        if args.distance_threshold:
            setp("DistanceThreshold", GLib.Variant("u", args.distance_threshold))
        call(client, "org.freedesktop.GeoClue2.Client", "Start", None, None)
        out("started")
    except GLib.Error as e:
        out("error", step="Start", message=e.message)
        return 3

    def finish():
        try:
            call(client, "org.freedesktop.GeoClue2.Client", "Stop", None, None)
            out("stopped")
        except GLib.Error as e:
            out("error", step="Stop", message=e.message)
        loop.quit()
        return False

    GLib.timeout_add(int(args.seconds * 1000), finish)
    loop.run()
    return 0


if __name__ == "__main__":
    sys.exit(main())
