#!/usr/bin/python3 -I
"""A stand-in for a desktop's Access portal backend, for the rig's own session bus only.

xdg-desktop-portal exports its Camera portal only when a backend provides org.freedesktop.impl.portal.Access (camera.c,
init_camera: "The camera portal requires an access impl"). This one answers every AccessDialog with response 0 (granted) and
prints each call, so a portal client in the rig gets its camera without a person and without a desktop.
Usage: access-standin.py   (DBUS_SESSION_BUS_ADDRESS of the rig's own bus); it runs until killed.
"""
import sys

from gi.repository import Gio, GLib

NAME = "org.freedesktop.impl.portal.desktop.rig"
XML = """
<node>
  <interface name="org.freedesktop.impl.portal.Access">
    <method name="AccessDialog">
      <arg type="o" name="handle" direction="in"/>
      <arg type="s" name="app_id" direction="in"/>
      <arg type="s" name="parent_window" direction="in"/>
      <arg type="s" name="title" direction="in"/>
      <arg type="s" name="subtitle" direction="in"/>
      <arg type="s" name="body" direction="in"/>
      <arg type="a{sv}" name="options" direction="in"/>
      <arg type="u" name="response" direction="out"/>
      <arg type="a{sv}" name="results" direction="out"/>
    </method>
  </interface>
</node>
"""


def on_call(_conn, _sender, _path, _iface, method, params, invocation):
    if method == "AccessDialog":
        print(f"access-standin: AccessDialog app_id={params[1]!r} title={params[3]!r}: granted", flush=True)
        invocation.return_value(GLib.Variant("(ua{sv})", (0, {})))
    else:
        invocation.return_dbus_error("org.freedesktop.DBus.Error.UnknownMethod", method)


def main():
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    info = Gio.DBusNodeInfo.new_for_xml(XML)
    bus.register_object("/org/freedesktop/portal/desktop", info.interfaces[0], on_call, None, None)
    loop = GLib.MainLoop()

    def acquired(*_):
        print(f"access-standin: owns {NAME}", flush=True)

    def lost(*_):
        print(f"access-standin: could not own {NAME}", file=sys.stderr, flush=True)
        loop.quit()

    Gio.bus_own_name_on_connection(bus, NAME, Gio.BusNameOwnerFlags.NONE, acquired, lost)
    loop.run()
    return 1


if __name__ == "__main__":
    sys.exit(main())
