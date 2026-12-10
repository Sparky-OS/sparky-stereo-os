#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""sni.py: what each program has put by the clock as a StatusNotifierItem, read from the session bus (queue row 602).

sni.py list            one JSON line: every item the StatusNotifierWatcher registered, with its Id, Title, Category, Status,
                       IconName, ToolTip title and the labels of its menu (com.canonical.dbusmenu GetLayout), in order
sni.py activate ID     call Activate(0, 0) on the item whose Id is ID (what a left click on its icon sends)
sni.py menu ID LABEL   send the dbusmenu "clicked" event to the menu entry of item ID whose label is LABEL (& removed)
Plasma's own applets (volume, network, power, and an applet like the Lights entry) are not StatusNotifierItems: they are
read from the captures. Run inside the rig's session bus."""
import json
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)


def call(name, path, iface, method, args, reply):
    return bus.call_sync(name, path, iface, method, args, GLib.VariantType(reply) if reply else None,
                         Gio.DBusCallFlags.NONE, 5000, None)


def items():
    v = call("org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher", "org.freedesktop.DBus.Properties", "Get",
             GLib.Variant("(ss)", ("org.kde.StatusNotifierWatcher", "RegisteredStatusNotifierItems")), "(v)")
    out = []
    for entry in v.unpack()[0]:
        name, _, path = entry.partition("/")
        path = "/" + path if path else "/StatusNotifierItem"
        props = call(name, path, "org.freedesktop.DBus.Properties", "GetAll",
                     GLib.Variant("(s)", ("org.kde.StatusNotifierItem",)), "(a{sv})").unpack()[0]
        item = {"service": name, "path": path}
        for k in ("Id", "Title", "Category", "Status", "IconName", "Menu", "ItemIsMenu"):
            item[k] = props.get(k)
        tip = props.get("ToolTip")
        item["ToolTipTitle"] = tip[2] if tip else None
        item["menu_labels"] = labels(name, props.get("Menu")) if props.get("Menu") else []
        out.append(item)
    return out


def walk(node, depth, out):
    ident, p, children = node
    label = p.get("label")
    if label is not None and p.get("visible", True):
        out.append({"id": ident, "label": label, "depth": depth, "enabled": p.get("enabled", True),
                    "type": p.get("type", "standard"), "toggle": p.get("toggle-state")})
    for c in children:
        walk(c, depth + 1, out)


def labels(name, menu_path):
    try:
        call(name, menu_path, "com.canonical.dbusmenu", "AboutToShow", GLib.Variant("(i)", (0,)), "(b)")
    except GLib.Error:
        pass
    layout = call(name, menu_path, "com.canonical.dbusmenu", "GetLayout", GLib.Variant("(iias)", (0, -1, [])),
                  "(u(ia{sv}av))").unpack()[1]
    out = []
    walk(layout, 0, out)
    for e in out:
        # submenus: ask each one so its entries (a program's profile list) are filled
        if e["depth"] == 1:
            try:
                call(name, menu_path, "com.canonical.dbusmenu", "AboutToShow", GLib.Variant("(i)", (e["id"],)), "(b)")
            except GLib.Error:
                pass
    layout = call(name, menu_path, "com.canonical.dbusmenu", "GetLayout", GLib.Variant("(iias)", (0, -1, [])),
                  "(u(ia{sv}av))").unpack()[1]
    out = []
    walk(layout, 0, out)
    return out


def find(ident):
    for it in items():
        if it["Id"] == ident:
            return it
    raise SystemExit("no item with Id %s" % ident)


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "list":
        print(json.dumps(items(), ensure_ascii=False))
    elif cmd == "activate":
        it = find(sys.argv[2])
        call(it["service"], it["path"], "org.kde.StatusNotifierItem", "Activate", GLib.Variant("(ii)", (0, 0)), None)
        print("activated", it["Id"])
    elif cmd == "menu":
        it = find(sys.argv[2])
        want = sys.argv[3]
        for e in it["menu_labels"]:
            if e["label"].replace("&", "") == want:
                call(it["service"], it["Menu"], "com.canonical.dbusmenu", "Event",
                     GLib.Variant("(isvu)", (e["id"], "clicked", GLib.Variant("s", ""), 0)), None)
                print("clicked", want)
                break
        else:
            raise SystemExit("no entry %s" % want)
