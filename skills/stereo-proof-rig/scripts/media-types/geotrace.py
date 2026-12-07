#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""geotrace.py: load a KWin script that stays loaded and prints every frame geometry of every window as it changes
("GEOTRACE <ms> <class> x,y,wxh", into KWin's log), from the rig's D-Bus session (row 642, continuation 10)."""
import os
import time

import gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

tag = "GEOTRACE%d" % int(time.monotonic() * 1000)
js = os.path.join(os.environ["XDG_RUNTIME_DIR"], tag + ".js")
with open(js, "w") as f:
    f.write("""
function d(w) { var g = w.frameGeometry; return String(w.resourceClass) + " " + g.x + "," + g.y + "," + g.width + "x" + g.height; }
function watch(w) {
    print("GEOTRACE " + Date.now() + " ADDED " + d(w));
    w.frameGeometryChanged.connect(function () { print("GEOTRACE " + Date.now() + " " + d(w)); });
}
workspace.windowAdded.connect(watch);
var ws = workspace.stackingOrder;
for (var i = 0; i < ws.length; i++) watch(ws[i]);
""")
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
sid = bus.call_sync("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "loadScript", GLib.Variant("(ss)", (js, tag)),
                    GLib.VariantType("(i)"), Gio.DBusCallFlags.NONE, 5000, None).unpack()[0]
for path in ("/Scripting/Script%d" % sid, "/%d" % sid):
    try:
        bus.call_sync("org.kde.KWin", path, "org.kde.kwin.Script", "run", None, None, Gio.DBusCallFlags.NONE, 5000, None)
        print("loaded", tag)
        break
    except GLib.Error:
        pass
