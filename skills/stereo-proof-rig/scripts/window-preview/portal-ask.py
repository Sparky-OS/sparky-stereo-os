"""portal-ask.py SECONDS [TYPES] (row 1309, step 7): ask the session's xdg-desktop-portal for a screencast of one
window (TYPES 2) or one output (1), as a sharing program does (CreateSession, SelectSources, Start), so that the
portal's backend shows its chooser; prints each step's answer and waits SECONDS before it leaves, while the rig
captures the chooser. Nothing is chosen: the rig closes the chooser itself."""
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

wait = float(sys.argv[1])
types = int(sys.argv[2]) if len(sys.argv) > 2 else 2
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
sender = bus.get_unique_name()[1:].replace(".", "_")
loop = GLib.MainLoop()
state = {"n": 0}


def request(method, args, token):
    path = "/org/freedesktop/portal/desktop/request/%s/%s" % (sender, token)
    answer = {}

    def on_response(_c, _s, _p, _i, _sig, params):
        answer["code"], answer["results"] = params.unpack()
        loop.quit()

    sub = bus.signal_subscribe(None, "org.freedesktop.portal.Request", "Response", path, None, Gio.DBusSignalFlags.NONE, on_response)
    bus.call_sync("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "org.freedesktop.portal.ScreenCast", method,
                  args, None, Gio.DBusCallFlags.NONE, 20000, None)
    return sub, answer


try:
    version = bus.call_sync("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "org.freedesktop.DBus.Properties", "Get",
                            GLib.Variant("(ss)", ("org.freedesktop.portal.ScreenCast", "version")), None, Gio.DBusCallFlags.NONE, 20000, None)
    print("ScreenCast version", version.unpack()[0], flush=True)
    sub, answer = request("CreateSession", GLib.Variant("(a{sv})", ({"handle_token": GLib.Variant("s", "wp1309a"),
                                                                       "session_handle_token": GLib.Variant("s", "wp1309s")},)), "wp1309a")
    GLib.timeout_add_seconds(20, loop.quit)
    loop.run()
    bus.signal_unsubscribe(sub)
    print("CreateSession", answer.get("code"), answer.get("results"), flush=True)
    session = answer["results"]["session_handle"]
    sub, answer = request("SelectSources", GLib.Variant("(oa{sv})", (session, {"handle_token": GLib.Variant("s", "wp1309b"),
                                                                                "types": GLib.Variant("u", types),
                                                                                "multiple": GLib.Variant("b", False)})), "wp1309b")
    GLib.timeout_add_seconds(20, loop.quit)
    loop.run()
    bus.signal_unsubscribe(sub)
    print("SelectSources", answer.get("code"), answer.get("results"), flush=True)
    sub, answer = request("Start", GLib.Variant("(osa{sv})", (session, "", {"handle_token": GLib.Variant("s", "wp1309c")})), "wp1309c")
    print("Start asked; the chooser should show", flush=True)
    GLib.timeout_add(int(wait * 1000), loop.quit)
    loop.run()
    print("Start", answer.get("code", "no answer yet"), answer.get("results"), flush=True)
except GLib.Error as e:
    print("portal error:", e.message, flush=True)
    sys.exit(1)
