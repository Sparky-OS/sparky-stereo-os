#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# drive.py STEPS: inside a login of the rig (run from the login rig's DESKTOP_PROBE, with plasmashell's environment),
# start the Stereo Browser on a page and run the steps of a row, one per line ("#" starts a comment):
#   browser URL [pref=value ...]   a new profile (network through the rig's allow-list proxy), Marionette on 2828
#   wait S | shot NAME | fake STEP... | js NAME EXPR | chromejs NAME EXPR | waitjs S EXPR | windows NAME
#   kwin JS | plasma JS | maximize | inject FILE (a script put into the page's own world) | log TEXT
#   clicknow TEXT (a click on the element with that text, no wait after it) | timed NAME T... (shots NAME-T at T seconds
#   after the end of the last js, fake or click step, the time each was taken in shots.jsonl as "after")
# Results go to $CASE: NAME.png (ScreenShot2 CaptureScreen of Virtual-0: both eyes side by side on a 3D output),
# shots.jsonl, NAME.json, steps.log (each step with its UTC time). Row 1207.
import json, os, shlex, subprocess, sys, time
sys.path.insert(0, "/rig-scripts")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from capture import capture
from marionette import Marionette
from PIL import Image
import gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

CASE = os.environ["CASE"]
RUN = os.environ["XDG_RUNTIME_DIR"]
STEPLOG = open(os.path.join(CASE, "steps.log"), "a")

def note(*a):
    line = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()) + " " + " ".join(str(x) for x in a)
    STEPLOG.write(line + "\n"); STEPLOG.flush(); print(line, flush=True)

PROXY = os.environ.get("PROXY_HOST", "rig-proxy")
BASE_PREFS = {
    "network.proxy.type": 1, "network.proxy.ssl": PROXY, "network.proxy.ssl_port": 3128,
    "network.proxy.http": PROXY, "network.proxy.http_port": 3128, "network.proxy.no_proxies_on": "localhost, 127.0.0.1",
    "network.proxy.share_proxy_settings": True,
    "network.dns.disablePrefetch": True, "network.prefetch-next": False,
    "network.captive-portal-service.enabled": False, "network.connectivity-service.enabled": False,
    "browser.shell.checkDefaultBrowser": False, "browser.startup.homepage_override.mstone": "ignore",
    "browser.aboutwelcome.enabled": False, "datareporting.policy.dataSubmissionEnabled": False,
    "toolkit.telemetry.enabled": False, "app.normandy.enabled": False, "marionette.port": 2828,
    "browser.tabs.warnOnClose": False, "browser.sessionstore.resume_from_crash": False,
}

class Fake:
    def __init__(self):
        self.p = None
    def run(self, steps):
        if self.p is None:
            fin = os.path.join(RUN, "fi.in"); fack = os.path.join(RUN, "fi.ack")
            for f in (fin, fack):
                if os.path.exists(f): os.unlink(f)
                os.mkfifo(f)
            self.p = subprocess.Popen([os.path.join(CASE, "bin", "fakeinput"), "--serve", fin, fack],
                                      stdout=open(os.path.join(CASE, "fakeinput.log"), "a"), stderr=subprocess.STDOUT)
            self.w = open(fin, "w"); self.ack = open(fack, "r")
            time.sleep(0.8)
        self.w.write(" ".join(steps) + "\n"); self.w.flush()
        a = self.ack.readline().strip()
        if a != "ok":
            raise RuntimeError("fakeinput refused: %s (%s)" % (" ".join(steps), a))

def bus():
    return Gio.bus_get_sync(Gio.BusType.SESSION, None)

def kwin_script(js):
    tag = "R1207%d" % int(time.monotonic() * 1000)
    path = os.path.join(RUN, tag + ".js"); open(path, "w").write(js)
    b = bus()
    sid = b.call_sync("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "loadScript", GLib.Variant("(ss)", (path, tag)), GLib.VariantType("(i)"), Gio.DBusCallFlags.NONE, 5000, None).unpack()[0]
    for p in ("/Scripting/Script%d" % sid, "/%d" % sid):
        try:
            b.call_sync("org.kde.KWin", p, "org.kde.kwin.Script", "run", None, None, Gio.DBusCallFlags.NONE, 5000, None); break
        except GLib.Error:
            pass
    time.sleep(0.6)
    b.call_sync("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "unloadScript", GLib.Variant("(s)", (tag,)), GLib.VariantType("(b)"), Gio.DBusCallFlags.NONE, 5000, None)
    os.unlink(path)
    return tag

def kwin_print(js_body, name):
    # the script prints one line "TAG JSON"; read it back from the session log
    tag = "W1207%d" % int(time.monotonic() * 1000)
    kwin_script(js_body.replace("@TAG@", tag))
    time.sleep(0.4)
    for line in reversed(open(os.path.join(CASE, "session.log"), errors="replace").read().splitlines()):
        i = line.find(tag + " ")
        if i >= 0:
            data = json.loads(line[i + len(tag) + 1:])
            json.dump(data, open(os.path.join(CASE, name + ".json"), "w"), indent=1)
            return data
    note("WARN no kwin print for", name)
    return None

WINDOWS_JS = """
var out = []; var ws = workspace.stackingOrder;
for (var i = 0; i < ws.length; i++) { var w = ws[i];
  out.push({caption: w.caption, cls: String(w.resourceClass), fg: [w.frameGeometry.x, w.frameGeometry.y, w.frameGeometry.width, w.frameGeometry.height],
    active: w.active, normal: w.normalWindow, popup: w.popupWindow, dock: w.dock, desktop: w.desktopWindow, keepAbove: w.keepAbove,
    appletPopup: w.appletPopup !== undefined ? w.appletPopup : null, opacity: w.opacity}); }
print("@TAG@ " + JSON.stringify(out));
"""

def shot(name, extra=None):
    info, px = capture("CaptureScreen", ("Virtual-0",))
    Image.fromarray(px).save(os.path.join(CASE, name + ".png"))
    with open(os.path.join(CASE, "shots.jsonl"), "a") as f:
        f.write(json.dumps({"name": name, "t": time.time(), **(extra or {}),
                            **{k: (v if isinstance(v, (int, float, str, bool)) else str(v)) for k, v in info.items()}}) + "\n")

def main():
    steps = [l.rstrip("\n") for l in open(sys.argv[1])]
    fake = Fake(); m = None; browser = None; servers = []
    mark = time.time()
    for raw in steps:
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        word, _, rest = line.partition(" ")
        note("STEP", line[:300])
        try:
            if word == "browser":
                parts = shlex.split(rest); url = parts[0]
                prefs = dict(BASE_PREFS)
                for kv in parts[1:]:
                    k, _, v = kv.partition("=")
                    prefs[k] = json.loads(v)
                prof = os.path.join(CASE, "profile"); os.makedirs(prof, exist_ok=True)
                with open(os.path.join(prof, "user.js"), "w") as f:
                    for k, v in prefs.items():
                        f.write("user_pref(%s, %s);\n" % (json.dumps(k), json.dumps(v)))
                env = dict(os.environ)
                env["MOZ_LOG"] = os.environ.get("ROW_MOZ_LOG", "sync,WebGLStereo:4")
                env["WAYLAND_DEBUG"] = "client"
                exe = os.environ.get("BROWSER", "sparky-stereo-browser")
                browser = subprocess.Popen([exe, "--marionette", "-remote-allow-system-access", "--profile", prof, "--new-instance", url],
                                           stdout=open(os.path.join(CASE, "browser.out"), "w"), stderr=subprocess.STDOUT, env=env)
                note("browser pid", browser.pid)
                m = Marionette(timeout=90); m.session()
            elif word == "navigate":
                m.navigate(rest)
            elif word == "canvaspng":
                # the page's first canvas as PNG through its own toDataURL (the drawing buffer is preserved)
                name, _, sel = rest.partition(" ")
                url = m.js("return document.querySelector(arguments[0] || 'canvas').toDataURL('image/png')", [sel or "canvas"])
                import base64
                open(os.path.join(CASE, name + ".png"), "wb").write(base64.b64decode(url.split(",", 1)[1]))
            elif word == "wait":
                time.sleep(float(rest))
            elif word == "shot":
                shot(rest)
            elif word == "timed":
                name, *times = rest.split()
                for t in times:
                    delay = mark + float(t) - time.time()
                    if delay > 0:
                        time.sleep(delay)
                    took = time.time() - mark
                    shot("%s-%s" % (name, t), {"after": round(took, 3)})
                    note("  %s-%s taken %.3f s after the action" % (name, t, took))
            elif word == "fake":
                fake.run(rest.split())
                mark = time.time()
            elif word in ("js", "chromejs"):
                name, _, expr = rest.partition(" ")
                v = m.js(expr, chrome=(word == "chromejs"))
                mark = time.time()
                json.dump(v, open(os.path.join(CASE, name + ".json"), "w"), indent=1)
                note("  ->", json.dumps(v)[:400])
            elif word == "waitjs":
                secs, _, expr = rest.partition(" "); t0 = time.time(); v = None
                while time.time() - t0 < float(secs):
                    try:
                        v = m.js(expr)
                    except Exception as e:
                        v = None
                    if v:
                        break
                    time.sleep(1)
                note("  waited %.1f s ->" % (time.time() - t0), json.dumps(v)[:200])
            elif word == "windows":
                kwin_print(WINDOWS_JS, rest)
            elif word == "kwin":
                kwin_script(rest)
            elif word == "plasma":
                r = bus().call_sync("org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell", "evaluateScript", GLib.Variant("(s)", (rest,)), GLib.VariantType("(s)"), Gio.DBusCallFlags.NONE, 20000, None).unpack()[0]
                note("  plasma ->", r[:300])
            elif word == "maximize":
                kwin_script("var ws = workspace.stackingOrder; for (var i = 0; i < ws.length; i++) { var w = ws[i]; if (w.normalWindow && String(w.resourceClass).indexOf('" + rest + "') >= 0) { w.setMaximize(true, true); workspace.activeWindow = w; } }")
            elif word == "inject":
                src = open(rest).read()
                m.js("const s = document.createElement('script'); s.textContent = arguments[0]; document.documentElement.appendChild(s); s.remove(); return true;", [src])
            elif word in ("clicktext", "hovertext", "recttext", "clicknow"):
                # the visible element whose own text is TEXT (the smallest), found in the page, then a click or a hover
                # through KWin's fake input at its centre on the screen (the page's CSS pixels are the output's here)
                r = m.js("""const want = arguments[0]; let best = null;
                  for (const e of document.querySelectorAll('body *')) { const t = (e.innerText || '').trim();
                    if (t !== want) continue; const r = e.getBoundingClientRect(); if (r.width < 2 || r.height < 2) continue;
                    if (!best || r.width * r.height < best.w * best.h) best = {x: r.x, y: r.y, w: r.width, h: r.height}; }
                  return best ? {x: mozInnerScreenX + best.x + best.w / 2, y: mozInnerScreenY + best.y + best.h / 2, rect: best} : null;""", [rest])
                note("  ->", json.dumps(r))
                if r and word != "recttext":
                    steps2 = ["m:%d,%d" % (round(r["x"]), round(r["y"])), "s:400"]
                    if word == "clicktext":
                        steps2 += ["b:272", "s:1200"]
                    elif word == "clicknow":
                        steps2 += ["b:272"]
                    fake.run(steps2)
                    mark = time.time()
            elif word == "clickjs":
                # a page script returns {x, y} on the screen; a click there through KWin's fake input
                r = m.js(rest)
                note("  ->", json.dumps(r))
                if r:
                    fake.run(["m:%d,%d" % (round(r["x"]), round(r["y"])), "s:400", "b:272", "s:1200"])
            elif word == "movejs":
                r = m.js(rest)
                note("  ->", json.dumps(r))
                if r:
                    fake.run(["m:%d,%d" % (round(r["x"]), round(r["y"])), "s:600"])
            elif word == "geometry":
                cls, x, y, w, h = rest.split()
                kwin_script("var ws = workspace.stackingOrder; for (var i = 0; i < ws.length; i++) { var w = ws[i]; if (w.normalWindow && String(w.resourceClass).indexOf('%s') >= 0) { w.setMaximize(false, false); w.frameGeometry = {x: %s, y: %s, width: %s, height: %s}; workspace.activeWindow = w; } }" % (cls, x, y, w, h))
            elif word == "pin":
                # the panel applet's pop-up: its pin button is the last icon of its header (frame right - 16, top + 30)
                ws = kwin_print(WINDOWS_JS, rest or "pin-windows") or []
                pops = [w for w in ws if w.get("appletPopup")] or [w for w in ws if w["cls"] == "plasmashell" and not w.get("dock") and not w.get("desktop") and w["fg"][2] < 900]
                note("  popups", json.dumps(pops)[:300])
                if pops:
                    x, y, w, h = pops[-1]["fg"]
                    fake.run(["m:%d,%d" % (x + w - 16, y + 30), "s:400", "b:272", "s:1000"])
            elif word == "menukeys":
                # the browser's context menu: the visible item whose label holds TEXT, reached by the keyboard, then opened
                items = m.js("""const pop = document.getElementById('contentAreaContextMenu'); if (!pop) return null;
                  return [...pop.children].filter(e => !e.hidden && !e.collapsed && e.localName !== 'menuseparator' && e.getBoundingClientRect().height > 0).map(e => e.getAttribute('label') || e.id);""", chrome=True)
                note("  menu", json.dumps(items))
                if items:
                    idx = next((i for i, t in enumerate(items) if t and rest in t), None)
                    if idx is not None:
                        fake.run(["k:108", "s:120"] * (idx + 1) + ["k:106", "s:1200"])
            elif word == "serve":
                # a folder of local pages over HTTP on 127.0.0.1 (a built page that loads its assets by absolute path)
                d, _, port = rest.partition(" ")
                servers.append(subprocess.Popen([sys.executable, "-m", "http.server", port or "8750", "--bind", "127.0.0.1",
                                                 "--directory", d], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
                time.sleep(1)
            elif word == "log":
                note("LOG", rest)
            else:
                note("UNKNOWN STEP", word)
        except Exception as e:
            note("ERROR", word, repr(e)[:500])
    if browser:
        try:
            m.cmd("Marionette:Quit", {"flags": ["eForceQuit"]})
        except Exception:
            pass
        try:
            browser.wait(15)
        except Exception:
            browser.kill()
    for server in servers:
        server.terminate()
    note("DONE")

main()
