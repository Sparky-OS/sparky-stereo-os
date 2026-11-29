#!/usr/bin/python3
# notify-standin.py LOG POLICY: a stand-in for Plasma's notification server on the session bus of a rig computer.
# Every notification a program sends (bluedevil's pairing and access requests, KDE Connect's pairing request) is written to
# LOG as one JSON line with its text and its buttons, so a row can read exactly what the person would have seen.
# POLICY is a JSON file read at every notification: {"answers": [{"match": "TEXT", "button": "LABEL", "after": SECONDS}]}.
# The first answer whose TEXT is in the notification's title or body and whose button the notification has presses that
# button, as a person's click does (ActionInvoked, then NotificationClosed); no such answer leaves the notification
# unanswered, the way a request nobody looks at stays on the screen. Written for the row 990 rig (skill audio, bench/bt-two-computers).
import json
import sys
import time

import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

LOG, POLICY = sys.argv[1], sys.argv[2]
IFACE = "org.freedesktop.Notifications"


def log(event):
    event["time"] = time.strftime("%Y-%m-%dT%H:%M:%S%z")
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps(event, ensure_ascii=False) + "\n")


def policy():
    try:
        with open(POLICY, encoding="utf-8") as f:
            return json.load(f).get("answers", [])
    except (OSError, ValueError):
        return []


class Server(dbus.service.Object):
    def __init__(self, bus):
        super().__init__(bus, "/org/freedesktop/Notifications")
        self.next_id = 1

    @dbus.service.method(IFACE, in_signature="", out_signature="as")
    def GetCapabilities(self):
        return ["actions", "body", "body-markup", "persistence"]

    @dbus.service.method(IFACE, in_signature="", out_signature="ssss")
    def GetServerInformation(self):
        return ("rig-notify-standin", "Sparky Stereo OS rig", "1", "1.2")

    @dbus.service.method(IFACE, in_signature="susssasa{sv}i", out_signature="u")
    def Notify(self, app, replaces, icon, summary, body, actions, hints, timeout):
        nid = int(replaces) or self.next_id
        if not replaces:
            self.next_id += 1
        pairs = [(str(actions[i]), str(actions[i + 1])) for i in range(0, len(actions) - 1, 2)]
        hint_text = {str(k): str(v) for k, v in hints.items() if isinstance(v, (dbus.String, str))}
        log({"event": "notify", "id": nid, "app": str(app), "summary": str(summary), "body": str(body),
             "buttons": [label for _, label in pairs], "hints": hint_text})
        for answer in policy():
            text = answer.get("match", "")
            if not text or (text not in str(summary) and text not in str(body)):
                continue
            key = next((k for k, label in pairs if label == answer.get("button")), None)
            if key is None:
                log({"event": "no-such-button", "id": nid, "wanted": answer.get("button")})
                continue
            GLib.timeout_add(int(1000 * float(answer.get("after", 1))), self.press, nid, key, answer.get("button"))
            break
        return dbus.UInt32(nid)

    def press(self, nid, key, label):
        log({"event": "pressed", "id": nid, "button": label})
        self.ActionInvoked(dbus.UInt32(nid), key)
        self.NotificationClosed(dbus.UInt32(nid), dbus.UInt32(2))
        return False

    @dbus.service.method(IFACE, in_signature="u", out_signature="")
    def CloseNotification(self, nid):
        log({"event": "closed-by-program", "id": int(nid)})
        self.NotificationClosed(nid, dbus.UInt32(3))

    @dbus.service.signal(IFACE, signature="uu")
    def NotificationClosed(self, nid, reason):
        pass

    @dbus.service.signal(IFACE, signature="us")
    def ActionInvoked(self, nid, key):
        pass


DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
name = dbus.service.BusName(IFACE, bus, do_not_queue=True)
server = Server(bus)
log({"event": "started"})
GLib.MainLoop().run()
