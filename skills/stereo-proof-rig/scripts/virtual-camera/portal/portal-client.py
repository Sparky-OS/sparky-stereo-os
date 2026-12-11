#!/usr/bin/python3 -I
"""A portal camera client, as a sandboxed program reaches a camera: the Camera portal, then GStreamer on the portal's remote.

It asks org.freedesktop.portal.Camera for access (AccessCamera, answered through the Request's Response signal), opens the
PipeWire remote the portal hands over (OpenPipeWireRemote, one file descriptor), and negotiates one buffer from the camera
node named on the command line with pipewiresrc on that descriptor. It sets no mode unless CAPS is given.
Usage: portal-client.py NODE_NAME [CAPS]   (DBUS_SESSION_BUS_ADDRESS of the rig's bus, xdg-desktop-portal running)
Prints "access N" (0 granted), "remote fd N", the pipeline and "eos" or "error TEXT"; exits 0 when the pipeline negotiated.
"""
import sys

import gi

gi.require_version("Gst", "1.0")
from gi.repository import Gio, GLib, Gst  # noqa: E402

DEST = "org.freedesktop.portal.Desktop"
PATH = "/org/freedesktop/portal/desktop"


def access_camera(bus):
    token = "cm682"
    sender = bus.get_unique_name()[1:].replace(".", "_")
    request = f"/org/freedesktop/portal/desktop/request/{sender}/{token}"
    loop = GLib.MainLoop()
    answer = {}

    def on_response(_c, _s, _p, _i, _sig, params, _d):
        answer["response"] = params[0]
        loop.quit()

    sub = bus.signal_subscribe(DEST, "org.freedesktop.portal.Request", "Response", request, None,
                               Gio.DBusSignalFlags.NO_MATCH_RULE, on_response, None)
    bus.call_sync(DEST, PATH, "org.freedesktop.portal.Camera", "AccessCamera",
                  GLib.Variant("(a{sv})", ({"handle_token": GLib.Variant("s", token)},)),
                  GLib.VariantType("(o)"), Gio.DBusCallFlags.NONE, 10000, None)
    GLib.timeout_add_seconds(10, loop.quit)
    loop.run()
    bus.signal_unsubscribe(sub)
    return answer.get("response", -1)


def open_remote(bus):
    reply, fds = bus.call_with_unix_fd_list_sync(DEST, PATH, "org.freedesktop.portal.Camera", "OpenPipeWireRemote",
                                                 GLib.Variant("(a{sv})", ({},)), GLib.VariantType("(h)"),
                                                 Gio.DBusCallFlags.NONE, 10000, None, None)
    return fds.get(reply[0])


def main():
    if len(sys.argv) < 2:
        print(__doc__, file=sys.stderr)
        return 2
    node = sys.argv[1]
    caps = sys.argv[2] if len(sys.argv) > 2 else None
    Gst.init(None)
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    response = access_camera(bus)
    print(f"access {response}", flush=True)
    if response != 0:
        return 1
    fd = open_remote(bus)
    print(f"remote fd {fd}", flush=True)
    src = Gst.ElementFactory.make("pipewiresrc")
    src.set_property("fd", fd)
    src.set_property("target-object", node)
    src.set_property("num-buffers", 1)
    src.set_property("stream-properties",
                     Gst.Structure.from_string("props,media.type=Video,media.category=Capture,media.role=Camera")[0])
    pipeline = Gst.Pipeline.new("portal-client")
    sink = Gst.ElementFactory.make("fakesink")
    pipeline.add(src)
    pipeline.add(sink)
    if caps:
        filt = Gst.ElementFactory.make("capsfilter")
        filt.set_property("caps", Gst.Caps.from_string(caps))
        pipeline.add(filt)
        src.link(filt)
        filt.link(sink)
    else:
        src.link(sink)
    print(f"pipeline pipewiresrc fd={fd} target-object={node}{' ! ' + caps if caps else ''} ! fakesink", flush=True)
    pipeline.set_state(Gst.State.PLAYING)
    msg = pipeline.get_bus().timed_pop_filtered(15 * Gst.SECOND, Gst.MessageType.EOS | Gst.MessageType.ERROR)
    status = 1
    if msg is None:
        print("timeout", flush=True)
    elif msg.type == Gst.MessageType.EOS:
        print("eos", flush=True)
        status = 0
    else:
        err, _dbg = msg.parse_error()
        print(f"error {err.message}", flush=True)
    pipeline.set_state(Gst.State.NULL)
    return status


if __name__ == "__main__":
    sys.exit(main())
