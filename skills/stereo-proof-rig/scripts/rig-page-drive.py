#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""rig-page-drive.py OUT LANG CASE: run Display Settings' page (kcmshell6 kcm_kscreen) inside a rig row's session and set it
as a person does (row 1034, continuation 10).

Every click and key goes through KWin's fake input (one fakeinput client for the whole case); every place clicked comes
from the page's own report (kcm-page-report.so preloaded, KCM_PAGE_REPORT) plus KWin's client geometry of the window;
every wait asks the page or KWin, never a fixed sleep alone. Captures are KWin's ScreenShot2 of the rig's own output.
LANG: en_US, pt_BR or ja_JP. CASE: phone (the phone's screen: the resolution list, the transmission list, half the panel
chosen and applied, kept, then Automatic again; then the computer's own screen) or cast (a networked screen without split
eye). Writes OUT/page-LANG-CASE.json with every fact and step, the captures as OUT/page-LANG-CASE-STEP.png.
"""
import gettext, json, os, subprocess, sys, threading, time
import numpy as np
from PIL import Image
import gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

OUT, LANG, CASE = sys.argv[1:4]
TOOLS = os.path.dirname(os.path.abspath(__file__))
TAG = f"page-{LANG}-{CASE}"
REPORT = os.path.join(OUT, f"{TAG}-report.json")
KWINLOG = os.path.join(OUT, "kwin.log")
facts = {"lang": LANG, "case": CASE, "steps": [], "captures": {}}
T0 = time.monotonic()
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
OWN = {"name": None}


def log(step, **kw):
    kw.update(step=step, t=round(time.monotonic() - T0, 3), utc=time.strftime("%H:%M:%S", time.gmtime()))
    facts["steps"].append(kw)
    print(json.dumps(kw), flush=True)


def save_facts():
    with open(os.path.join(OUT, f"{TAG}.json"), "w") as f:
        json.dump(facts, f, indent=1, ensure_ascii=False)


def fail(why):
    facts["result"] = "FAIL: " + why
    log("fail", why=why)
    save_facts()
    sys.exit(1)


lang_code = LANG.split("_")[0] if LANG == "en_US" else LANG
tr_cat = gettext.translation("kcm_kscreen", localedir="/usr/share/locale", languages=[lang_code], fallback=True)


def tr(text):
    return tr_cat.gettext(text)


def report():
    try:
        with open(REPORT) as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def wait(pred, seconds, what):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        r = report()
        if r is not None:
            v = pred(r)
            if v:
                return v
        time.sleep(0.2)
    fail("timed out waiting for " + what)


def kwin_js(js_body, want_reply=True):
    tag = "C10JS%d" % int(time.monotonic() * 1000)
    path = os.path.join(os.environ["XDG_RUNTIME_DIR"], tag + ".js")
    with open(path, "w") as f:
        f.write(js_body.replace("@TAG@", tag))
    start = os.path.getsize(KWINLOG) if os.path.exists(KWINLOG) else 0
    sid = bus.call_sync("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "loadScript", GLib.Variant("(ss)", (path, tag)),
                        GLib.VariantType("(i)"), Gio.DBusCallFlags.NONE, 5000, None).unpack()[0]
    for p in ("/Scripting/Script%d" % sid, "/%d" % sid):
        try:
            bus.call_sync("org.kde.KWin", p, "org.kde.kwin.Script", "run", None, None, Gio.DBusCallFlags.NONE, 5000, None)
            break
        except GLib.Error:
            pass
    line = None
    for _ in range(60):
        time.sleep(0.05)
        if not want_reply:
            break
        with open(KWINLOG, errors="replace") as f:
            f.seek(start)
            for l in f:
                if tag + " " in l:
                    line = l.split(tag + " ", 1)[1].strip()
        if line:
            break
    bus.call_sync("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "unloadScript", GLib.Variant("(s)", (tag,)),
                  GLib.VariantType("(b)"), Gio.DBusCallFlags.NONE, 5000, None)
    os.unlink(path)
    return json.loads(line) if line else None


WINDOWS_JS = """var out = [];
var ws = workspace.stackingOrder;
for (var i = 0; i < ws.length; i++) { var w = ws[i];
  out.push({caption: w.caption, cls: String(w.resourceClass), cg: [w.clientGeometry.x, w.clientGeometry.y, w.clientGeometry.width, w.clientGeometry.height],
            output: w.output ? w.output.name : null, popup: w.popupWindow, active: w.active, normal: w.normalWindow}); }
var so = []; for (var j = 0; j < workspace.screens.length; j++) { var s = workspace.screens[j]; so.push({name: s.name, g: [s.geometry.x, s.geometry.y, s.geometry.width, s.geometry.height]}); }
print("@TAG@ " + JSON.stringify({windows: out, screens: so}));"""

PLACE_JS = """var ws = workspace.stackingOrder; var target = null;
for (var j = 0; j < workspace.screens.length; j++) { if (workspace.screens[j].name.indexOf("is762i") < 0) target = workspace.screens[j]; }
for (var i = 0; i < ws.length; i++) { var w = ws[i];
  if ((String(w.resourceClass).indexOf("kcmshell") >= 0 || String(w.resourceClass) == "kcm_kscreen") && w.normalWindow) {
    if (target) workspace.sendClientToScreen(w, target);
    w.setMaximize(true, true); workspace.activeWindow = w; } }
print("@TAG@ " + JSON.stringify({placed: target ? target.name : null}));"""


def page_window():
    state = kwin_js(WINDOWS_JS)
    if not state:
        return None, None
    for w in state["windows"]:
        if ("kcmshell" in w["cls"] or w["cls"] == "kcm_kscreen") and w["normal"]:
            return w, state
    return None, state


def capture(step):
    r, w = os.pipe()
    fds = Gio.UnixFDList.new()
    index = fds.append(w)
    os.close(w)
    options = {"native-resolution": GLib.Variant("b", True), "include-cursor": GLib.Variant("b", False)}
    data = bytearray()

    def drain():
        with os.fdopen(r, "rb") as f:
            while True:
                chunk = f.read(1 << 20)
                if not chunk:
                    break
                data.extend(chunk)

    reader = threading.Thread(target=drain, daemon=True)
    reader.start()
    res, _ = bus.call_with_unix_fd_list_sync("org.kde.KWin", "/org/kde/KWin/ScreenShot2", "org.kde.KWin.ScreenShot2", "CaptureScreen",
                                             GLib.Variant("(sa{sv}h)", (OWN["name"], options, index)), GLib.VariantType("(a{sv})"),
                                             Gio.DBusCallFlags.NONE, 30000, fds, None)
    info = res.unpack()[0]
    del fds
    reader.join(30)
    width, height, stride, fmt = info["width"], info["height"], info["stride"], info["format"]
    raw = np.frombuffer(bytes(data[: stride * height]), np.uint8).reshape(height, stride)
    if fmt in (4, 5, 6):
        px = raw[:, : 4 * width].reshape(height, width, 4)[..., [2, 1, 0]]
    elif fmt in (16, 17, 18):
        px = raw[:, : 4 * width].reshape(height, width, 4)[..., :3]
    else:
        fail("unhandled capture format %d" % fmt)
    name = f"{TAG}-{step}.png"
    Image.fromarray(np.ascontiguousarray(px), "RGB").save(os.path.join(OUT, name))
    with open(os.path.join(OUT, f"{TAG}-{step}-report.json"), "w") as f:
        json.dump(report(), f, ensure_ascii=False)
    facts["captures"][step] = {"file": name, "size": [width, height]}
    log("capture", name=name, size=[width, height])


class Input:
    def __init__(self):
        self.inp, self.ack = os.path.join(OUT, f"{TAG}-fi.in"), os.path.join(OUT, f"{TAG}-fi.ack")
        os.mkfifo(self.inp)
        os.mkfifo(self.ack)
        self.proc = subprocess.Popen([os.path.join(TOOLS, "fakeinput"), "--serve", self.inp, self.ack],
                                     stdout=open(os.path.join(OUT, f"{TAG}-fakeinput.log"), "w"), stderr=subprocess.STDOUT)
        self.w = open(self.inp, "w")
        self.r = open(self.ack)

    def send(self, line):
        self.w.write(line + "\n")
        self.w.flush()
        answer = self.r.readline().strip()
        log("input", line=line, answer=answer)
        if answer != "ok":
            fail("fake input refused: " + line)


def centre(rect, cg):
    return cg[0] + rect[0] + rect[2] // 2, cg[1] + rect[1] + rect[3] // 2


def combos(r):
    return [i for i in r["items"] if "entries" in i]


def label_item(r, text):
    return next((i for i in r["items"] if i["text"] == text), None)


def combo_beside(r, label):
    lab = label_item(r, label)
    if not lab:
        return None
    ly = lab["rect"][1] + lab["rect"][3] / 2
    for c in combos(r):
        if c["rect"][1] <= ly <= c["rect"][1] + c["rect"][3] and c["rect"][0] > lab["rect"][0]:
            return c
    return None


def click(inp, rect, cg, why):
    x, y = centre(rect, cg)
    log("click", why=why, x=x, y=y)
    inp.send(f"m:{x},{y} s:120 b:272")


def choose(inp, cg, label, wanted_index, why):
    """Open the combo box beside LABEL with a click, then click the entry WANTED_INDEX in its open list."""
    c = wait(lambda r: combo_beside(r, label), 15, "the combo box beside " + label)
    if c["currentIndex"] == wanted_index:
        log("already", why=why, index=wanted_index)
        return c
    entry = c["entries"][wanted_index]
    click(inp, c["rect"], cg, "open " + why)
    wait(lambda r: (combo_beside(r, label) or {}).get("open"), 10, "the list of " + why + " to open")
    time.sleep(0.4)
    cands = []
    rep = report()
    for i in rep["items"]:
        if i["text"] == entry and "entries" not in i and i["rect"][3] > 0:
            cands.append(i)
    if not cands:
        fail("no entry %r in the open list of %s" % (entry, why))
    target = max(cands, key=lambda i: i["rect"][1])  # the list's delegate, not the closed box's own caption
    click(inp, target["rect"], cg, f"entry {wanted_index} {entry!r} of {why}")
    got = wait(lambda r: (lambda c2: c2 if c2 and c2["currentIndex"] == wanted_index and not c2["open"] else None)(combo_beside(r, label)),
               10, f"{why} at index {wanted_index}")
    log("chosen", why=why, index=wanted_index, text=got["currentText"])
    return got


def watch_windows():
    with open(os.path.join(OUT, f"{TAG}-windows.log"), "w") as f:
        while not facts.get("result"):
            try:
                st = kwin_js(WINDOWS_JS)
            except Exception as e:  # KWin gone at the row's end
                f.write(json.dumps({"error": str(e)}) + "\n")
                break
            f.write(json.dumps({"t": round(time.monotonic() - T0, 3), "state": st}) + "\n")
            f.flush()
            time.sleep(0.4)


def apply_and_keep(inp, cg):
    rep = report()
    apply_button = next((b for b in rep["buttons"] if b["role"] == 8), None)  # QDialogButtonBox::ApplyRole
    if not apply_button or not apply_button["enabled"]:
        fail("no enabled Apply button: %r" % [(b["text"], b["role"], b["enabled"]) for b in rep["buttons"]])
    click(inp, apply_button["rect"], cg, "Apply " + apply_button["text"])
    keep = tr("&Keep")
    time.sleep(0.5)
    doctor("after-apply-%d" % len([x for x in facts["steps"] if x["step"] == "click" and x["why"].startswith("Apply")]))
    win, state = page_window()
    log("window-after-apply", window=win, screens=state["screens"] if state else None)
    if win and win["output"] != OWN["name"]:
        facts.setdefault("windowMovedAtApply", []).append(win)
        kwin_js(PLACE_JS)
        for _ in range(30):
            w2, _st = page_window()
            if w2 and w2["output"] == OWN["name"] and w2["cg"][2] == 1920:
                break
            time.sleep(0.2)
        cg[:] = w2["cg"]
        log("window-put-back", window=w2)
        seq0 = (report() or {}).get("sequence", 0)
        wait(lambda r: r["tops"] and r["tops"][0]["size"] == [cg[2], cg[3]] and r["sequence"] > seq0 + 1, 10,
             "the page laid out again at the window's size")
    k = wait(lambda r: next((i for i in r["items"] if i["text"] == keep and i["enabled"]), None), 15, "the Keep button " + keep)
    capture_name = "keep-prompt-%d" % len([s for s in facts["steps"] if s["step"] == "click" and s["why"].startswith("Apply")])
    capture(capture_name)
    click(inp, k["rect"], cg, "Keep")
    wait(lambda r: not any(i["text"] == keep for i in r["items"]), 10, "the Keep prompt to close")
    wait(lambda r: not next((b for b in r["buttons"] if b["role"] == 8), {"enabled": False})["enabled"], 10, "Apply to grey out")
    log("applied")


def doctor(name):
    s = time.monotonic()
    p = subprocess.run(["timeout", "12", "kscreen-doctor", "-o"], capture_output=True, text=True)
    with open(os.path.join(OUT, f"{TAG}-doctor-{name}.out"), "w") as f:
        f.write(p.stdout + p.stderr)
    log("kscreen-doctor", name=name, exit=p.returncode, seconds=round(time.monotonic() - s, 2))
    return p.stdout


def main():
    env = dict(os.environ)
    env.update(LANG=f"{LANG}.UTF-8", LANGUAGE=lang_code, LC_ALL=f"{LANG}.UTF-8", XDG_CURRENT_DESKTOP="KDE", KDE_FULL_SESSION="true",
               KDE_SESSION_VERSION="6", QT_QUICK_CONTROLS_STYLE="org.kde.desktop", QT_QPA_PLATFORM="wayland",
               LD_PRELOAD=os.path.join(TOOLS, "kcm-page-report.so"), KCM_PAGE_REPORT=REPORT, QT_LOGGING_RULES="*.debug=false")
    env.pop("QT_MESSAGE_PATTERN", None)
    facts["strings"] = {k: tr(k) for k in ("Automatic", "Transmission resolution:", "Resolution:", "&Keep")}
    doctor("before")
    inp = Input()
    st0 = kwin_js(WINDOWS_JS)
    OWN["name"] = next(sc["name"] for sc in st0["screens"] if "is762i" not in sc["name"])
    og = next(sc["g"] for sc in st0["screens"] if sc["name"] == OWN["name"])
    inp.send(f"m:{og[0] + og[2] // 2},{og[1] + og[3] // 2}")  # the pointer on the person's own screen, where KWin opens a new window
    page = subprocess.Popen(["kcmshell6", "kcm_kscreen"], env=env, stdout=open(os.path.join(OUT, f"{TAG}-kcmshell.log"), "w"),
                            stderr=subprocess.STDOUT)
    log("started", pid=page.pid)
    win = None
    for _ in range(100):
        win, state = page_window()
        if win:
            break
        time.sleep(0.3)
    if not win:
        fail("the page's window never appeared")
    facts["openedOn"] = win["output"]
    log("opened", window=win)
    if win["output"] != OWN["name"]:
        kwin_js(PLACE_JS)
    prev = None
    for _ in range(50):  # the frame has stopped changing on the rig's own output
        win, state = page_window()
        if win and win["output"] == OWN["name"] and win["cg"] == prev:
            break
        prev = win["cg"] if win else None
        time.sleep(0.3)
    facts["window"], facts["screens"] = win, state["screens"]
    threading.Thread(target=watch_windows, daemon=True).start()
    log("window", window=win, screens=state["screens"])
    cg = win["cg"]
    wait(lambda r: combos(r), 30, "the page's combo boxes")
    time.sleep(1.0)
    rep = report()
    facts["first"] = {"items": [i["text"] for i in rep["items"] if i["text"]][:80], "buttons": [(b["text"], b["role"]) for b in rep["buttons"]]}
    target_name = "Flat Headset rig"
    facts["firstMessages"] = [i["text"] for i in rep["items"] if i["cls"].startswith("InlineMessage")]
    target = wait(lambda r: next((i for i in r["items"] if target_name in i["text"] and i["cls"].startswith("NavigationTabButton")), None), 15, "the screen " + target_name)
    click(inp, target["rect"], cg, "select the screen " + target_name)
    if CASE == "phone":
        res = wait(lambda r: combo_beside(r, tr("Resolution:")) if label_item(r, tr("Transmission resolution:")) else None, 15,
                   "the phone's Resolution and Transmission resolution")
        tx = combo_beside(report(), tr("Transmission resolution:"))
        facts["phone"] = {"resolutions": res["entries"], "resolutionCurrent": res["currentText"], "transmissions": tx["entries"],
                          "transmissionCurrent": tx["currentText"]}
        log("phone", **facts["phone"])
        capture("phone")
        click(inp, res["rect"], cg, "open the resolution list")
        wait(lambda r: (combo_beside(r, tr("Resolution:")) or {}).get("open"), 10, "the resolution list to open")
        time.sleep(0.5)
        capture("resolution-list")
        inp.send("k:1")
        wait(lambda r: not (combo_beside(r, tr("Resolution:")) or {}).get("open"), 10, "the resolution list to close")
        click(inp, tx["rect"], cg, "open the transmission list")
        wait(lambda r: (combo_beside(r, tr("Transmission resolution:")) or {}).get("open"), 10, "the transmission list to open")
        time.sleep(0.5)
        capture("transmission-list")
        inp.send("k:1")
        wait(lambda r: not (combo_beside(r, tr("Transmission resolution:")) or {}).get("open"), 10, "the transmission list to close")
        half = next((i for i, e in enumerate(tx["entries"]) if e.replace(" ", "").startswith(("960×540", "960x540"))), None)
        if half is None:
            fail("no half-panel entry in %r" % tx["entries"])
        choose(inp, cg, tr("Transmission resolution:"), half, "the transmission resolution")
        apply_and_keep(inp, cg)
        facts["chosenAt"] = time.monotonic()
        with open(os.path.join(OUT, "c10-chosen-uptime"), "w") as f:
            f.write(open("/proc/uptime").read().split()[0] + "\n")
        doctor("chosen")
        time.sleep(6)
        doctor("chosen-later")
        capture("chosen")
        choose(inp, cg, tr("Transmission resolution:"), 0, "the transmission resolution (Automatic)")
        apply_and_keep(inp, cg)
        with open(os.path.join(OUT, "c10-automatic-uptime"), "w") as f:
            f.write(open("/proc/uptime").read().split()[0] + "\n")
        doctor("automatic")
        time.sleep(4)
        capture("automatic")
        own = wait(lambda r: next((i for i in r["items"] if i["text"] == OWN["name"] and i["cls"].startswith("NavigationTabButton")), None), 5,
                   "the computer's own screen")
        click(inp, own["rect"], cg, "select the computer's own screen")
    time.sleep(1.5)
    r2 = report()
    res2 = combo_beside(r2, tr("Resolution:"))
    facts["other"] = {"transmissionShown": bool(label_item(r2, tr("Transmission resolution:"))),
                      "resolutions": res2["entries"] if res2 else None, "automaticFirst": bool(res2 and res2["entries"] and res2["entries"][0] == tr("Automatic"))}
    log("other", **facts["other"])
    capture("other")
    page.terminate()
    page.wait(10)
    facts["result"] = "done"
    save_facts()


main()
