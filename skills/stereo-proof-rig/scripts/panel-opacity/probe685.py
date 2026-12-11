#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# probe685.py COMMAND ...: one step of queue row 685's panel probe inside a running Plasma session of the login rig
# (stereo-proof-rig/scripts/login-splash/login.sh with DESKTOP_PROBE=/rig685/panel-probe.sh). Adapted from the skill's
# translucency-probe/probe.py (same D-Bus calls, KWin window log and capture).
#   state NAME              Plasma's own view of every panel (scripting: id, location, opacity, floating) and the
#                           in-memory plasmashellrc keys of [PlasmaViews][Panel ID] and [Updates] performed -> NAME.json
#   waitdocks TAG N         wait until N docks exist and their frames hold still; print KWin's windows
#   wall PATH [PLUGIN]      every desktop's wallpaper: PATH through org.kde.image (default) or org.sparky.stereoimage
#   maximize CAPTION        maximize the window with that caption and make it active (a KWin script, as a double click)
#   waitmax TAG CAPTION     wait until that window is maximized (its frame covers the output's width) and holds still
#   stable NAME             capture Virtual-0 until two captures 0.6 s apart are equal, save NAME.png and NAME.json
#   addpanel TEMPLATE       add a panel as the desktop's Add Panel menu does (its layout template through scripting)
#   setopacity MODE         set every panel's opacity through Plasma's scripting (adaptive, opaque, translucent)
# Every wait polls what it reads, with a deadline; a step that cannot do its job exits non-zero and says why.
import json
import os
import sys
import time

sys.path.insert(0, "/rig-scripts")
import numpy as np
from capture import capture
from gi.repository import Gio, GLib
from PIL import Image

CASE = os.environ["CASE"]
LOG = os.path.join(CASE, "session.log")
WINLOG = "/rig-scripts/translucency-probe/winlog/contents/code/main.js"
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)


def call(dest, path, iface, method, args=None, sig=None, reply="()", timeout=30000):
    params = GLib.Variant(sig, args) if sig else None
    r = bus.call_sync(dest, path, iface, method, params, GLib.VariantType(reply), Gio.DBusCallFlags.NONE, timeout, None)
    return r.unpack()


def evaluate(js):
    return call("org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell", "evaluateScript", (js,), "(s)", "(s)")[0]


def kwin_script(js, name):
    path = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), name + ".js")
    open(path, "w").write(js)
    sid = call("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "loadScript", (path, name), "(ss)", "(i)")[0]
    call("org.kde.KWin", f"/Scripting/Script{sid}", "org.kde.kwin.Script", "run")
    time.sleep(0.3)
    call("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "unloadScript", (name,), "(s)", "(b)")


def windows(tag):
    src = open(WINLOG).read().replace("TAGVALUE", tag)
    path = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), f"probewin-{tag}.js")
    open(path, "w").write(src)
    name = "probewin-" + tag
    sid = call("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "loadScript", (path, name), "(ss)", "(i)")[0]
    call("org.kde.KWin", f"/Scripting/Script{sid}", "org.kde.kwin.Script", "run")
    deadline = time.time() + 20
    out = []
    while time.time() < deadline:
        lines = [l for l in open(LOG, errors="replace") if f"PROBEWIN {tag} " in l]
        if any(f"PROBEWIN {tag} END" in l for l in lines):
            for l in lines:
                j = l.split(f"PROBEWIN {tag} ", 1)[1].strip()
                if j.startswith("{"):
                    out.append(json.loads(j))
            break
        time.sleep(0.2)
    call("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "unloadScript", (name,), "(s)", "(b)")
    if not out:
        sys.exit(f"windows {tag}: KWin printed nothing within 20 s")
    return out


def waitdocks(tag, n, timeout=60):
    deadline = time.time() + timeout
    last, i = None, 0
    while time.time() < deadline:
        i += 1
        ws = windows(f"{tag}{i}")
        frames = sorted((w["x"], w["y"], w["w"], w["h"]) for w in ws if w.get("dock"))
        if len(frames) >= n and frames == last:
            return ws
        last = frames
        time.sleep(0.6)
    sys.exit(f"waitdocks {tag}: no {n} stable dock(s) within {timeout} s (last {last})")


def waitmax(tag, caption, timeout=45):
    deadline = time.time() + timeout
    last, i = None, 0
    while time.time() < deadline:
        i += 1
        ws = windows(f"{tag}{i}")
        hit = [w for w in ws if w.get("caption") == caption]
        docks = sorted((w["x"], w["y"], w["w"], w["h"]) for w in ws if w.get("dock"))
        frame = (hit[0]["x"], hit[0]["y"], hit[0]["w"], hit[0]["h"]) if hit else None
        if hit and hit[0]["w"] >= 1800 and (frame, docks) == last:
            return ws
        last = (frame, docks)
        time.sleep(0.6)
    sys.exit(f"waitmax {tag}: {caption} not maximized and still within {timeout} s (last {last})")


STATE_JS = r"""
var out = {panels: [], views: {}, updates: ""};
var p = panels();
var views = ConfigFile("plasmashellrc", "PlasmaViews");
for (var i = 0; i < p.length; i++) {
    out.panels.push({id: p[i].id, location: p[i].location, opacity: p[i].opacity, floating: p[i].floating, height: p[i].height});
    var v = ConfigFile(views, "Panel " + p[i].id);
    var keys = {};
    var kl = v.keyList;
    for (var k = 0; k < kl.length; k++) keys[kl[k]] = String(v.readEntry(kl[k]));
    out.views["Panel " + p[i].id] = keys;
}
out.updates = String(ConfigFile("plasmashellrc", "Updates").readEntry("performed"));
out.desktops = [];
var ds = desktops();
for (var j = 0; j < ds.length; j++) {
    ds[j].currentConfigGroup = ["General"];
    out.desktops.push({id: ds[j].id, screen: ds[j].screen, wallpaperPlugin: ds[j].wallpaperPlugin, arrangement: String(ds[j].readConfig("arrangement"))});
}
print(JSON.stringify(out));
"""


def wall(path, plugin="org.kde.image"):
    js = ("var ds = desktops(); for (var i = 0; i < ds.length; i++) { var d = ds[i]; d.wallpaperPlugin = %s;"
          " d.currentConfigGroup = ['Wallpaper', %s, 'General']; d.writeConfig('Image', 'file://%s');"
          " d.writeConfig('FillMode', 2); }" % (json.dumps(plugin), json.dumps(plugin), path))
    evaluate(js)


def stable(name, timeout=30):
    deadline = time.time() + timeout
    prev = None
    while time.time() < deadline:
        info, px = capture("CaptureScreen", ("Virtual-0",))
        if prev is not None and np.array_equal(prev, px):
            Image.fromarray(px).save(os.path.join(CASE, name + ".png"))
            with open(os.path.join(CASE, name + ".json"), "w") as f:
                json.dump({k: (v if isinstance(v, (int, float, str, bool)) else str(v)) for k, v in info.items()}, f)
            return
        prev = px
        time.sleep(0.6)
    sys.exit(f"stable {name}: the screen did not hold still within {timeout} s")


def main():
    cmd, args = sys.argv[1], sys.argv[2:]
    if cmd == "state":
        out = evaluate(STATE_JS).strip()
        json.loads(out)
        open(os.path.join(CASE, args[0] + ".json"), "w").write(out + "\n")
        print(out)
    elif cmd == "addpanel":
        # as the desktop's Add Panel menu does (ShellCorona::addPanel runs the template through a script engine)
        evaluate('loadTemplate("%s")' % args[0])
    elif cmd == "setopacity":
        # as Plasma's scripting sets it for every panel (the panel settings' Opacity box writes the same mode)
        evaluate('var p = panels(); for (var i = 0; i < p.length; i++) p[i].opacity = %s;' % json.dumps(args[0]))
    elif cmd == "waitdocks":
        print(json.dumps(waitdocks(args[0], int(args[1]))))
    elif cmd == "wall":
        wall(args[0], args[1] if len(args) > 1 else "org.kde.image")
    elif cmd == "maximize":
        cap = json.dumps(args[0])
        kwin_script("var ws = workspace.stackingOrder; for (var i = 0; i < ws.length; i++) { if (ws[i].caption == %s) {"
                    " ws[i].setMaximize(true, true); workspace.activeWindow = ws[i]; } }" % cap, "probe685max")
    elif cmd == "waitmax":
        print(json.dumps(waitmax(args[0], args[1])))
    elif cmd == "stable":
        stable(args[0])
    else:
        sys.exit(f"unknown command {cmd}")


main()
