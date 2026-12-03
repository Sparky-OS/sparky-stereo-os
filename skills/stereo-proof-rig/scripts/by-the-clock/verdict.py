#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""verdict.py CASES: one line per expectation of the by-the-clock cases (queue row 602), PASS or FAIL, and the exit status 1 when
any fails or any case is missing. What only a picture can show (the pop-ups' look) is listed as LOOK with the picture to open."""
import json
import os
import re
import sys

CASES = sys.argv[1]
results = []


def load(case, name):
    path = os.path.join(CASES, case, name)
    if not os.path.exists(path):
        return None
    text = open(path, encoding="utf-8").read()
    if name.endswith(".json"):
        text = text.strip()
        return json.loads(text) if text else None
    return text


def check(label, ok, detail=""):
    results.append(("PASS" if ok else "FAIL", label, detail))


def sdk(case, name):
    d = load(case, name + ".json")
    if not d or "controllers" not in d:
        return None
    return d


def lights(d, rgb):
    return d is not None and len(d["controllers"]) == 2 and all(not c["all_black"] and c["first"] == rgb and c["parsed_whole"] for c in d["controllers"])


def black(d):
    return d is not None and len(d["controllers"]) == 2 and all(c["all_black"] for c in d["controllers"])


def items(case, name):
    d = load(case, name)
    return d if isinstance(d, list) else None


def openrgb_procs(case, name):
    text = load(case, name) or ""
    return [line for line in text.splitlines() if re.search(r"\sopenrgb\s", line)]


def windows(case, name):
    d = load(case, name)
    if isinstance(d, dict):
        d = d.get("windows")
    return d or []


# red: what a person has today on the published set
s = items("red-openrgb-en", "sni.json")
labels = [e["label"] for e in s[0]["menu_labels"] if e["depth"] == 1] if s else []
check("today: OpenRGB's own icon by the clock while it runs", bool(s) and s[0]["Id"] == "openrgb" and s[0]["Status"] == "Active")
check("today: its menu has Profiles and Lights Off", "Profiles" in labels and "Lights Off" in labels, ", ".join(labels))
check("today: a left click on it opens no window", not any(w.get("cls") == "org.openrgb.OpenRGB" for w in windows("red-openrgb-en", "w-left.json")))
check("today: closing its window ends OpenRGB and its icon", items("red-openrgb-en", "sni-after-close.json") == [] and not openrgb_procs("red-openrgb-en", "after-close.txt"))
s = items("red-openrgb-pt", "sni.json")
check("today: its menu stays English in a Portuguese session", bool(s) and s[0]["menu_labels"][0]["label"] == "Show/Hide")
check("today: OpenRGB not running, nothing by the clock", items("red-openrgb-not-running", "sni.json") == [])
check("today: LACT's window has no tray icon", items("red-others", "sni-lact.json") == [])
s = items("red-others", "sni-coolercontrol.json")
check("today: CoolerControl's window has its own icon", bool(s) and any(i["Id"] == "CoolerControl" for i in s))
# green: the Lights entry
for case in ("green-en-ready", "green-pt-ready"):
    d = sdk(case, "sdk")
    check(case + ": OpenRGB's server answers, two devices", d is not None and len(d["controllers"]) == 2)
check("green-en-no-server: the server does not answer", load("green-en-no-server", "sdk.json") == {"reachable": False})
check("green-en-absent: no StatusNotifierItem and no OpenRGB", items("green-en-absent", "sni.json") == [])
d = sdk("green-en-no-lights", "sdk")
check("green-en-no-lights: OpenRGB's server answers with no devices and no profiles", d is not None and d["controllers"] == [] and d["profiles"] == [])
a = "act-en"
check("act-en: at the start every LED is black, no profile active", black(sdk(a, "s1-open")) and sdk(a, "s1-open")["active"] == "")
check("act-en: profile Red chosen: red, Red active", lights(sdk(a, "s2-red"), "ff0000") and sdk(a, "s2-red")["active"] == "Red")
check("act-en: switch off: black, no profile active", black(sdk(a, "s3-off")) and sdk(a, "s3-off")["active"] == "")
check("act-en: switch on: red again, Red active", lights(sdk(a, "s4-on"), "ff0000") and sdk(a, "s4-on")["active"] == "Red")
check("act-en: profile Blue chosen: blue, Blue active", lights(sdk(a, "s5-blue"), "0000ff") and sdk(a, "s5-blue")["active"] == "Blue")
check("act-en: middle click on the entry: black", black(sdk(a, "s6-middle-off")))
check("act-en: OpenRGB stopped: out of reach", load(a, "s8-not-running.json") == {"reachable": False})
check("act-en: Start OpenRGB in the pop-up: the server answers", sdk(a, "s9-started") is not None)
check("act-en: switch on after the restart: Blue again", lights(sdk(a, "s10-on-again"), "0000ff") and sdk(a, "s10-on-again")["active"] == "Blue")
procs = openrgb_procs(a, "p11.txt")
check("act-en: Open OpenRGB: a second openrgb without --server", len(procs) == 2 and any(p.rstrip().endswith("/usr/bin/openrgb") for p in procs), " | ".join(p.strip() for p in procs))
def entry_loaded(mo):
    # the mo: step's lines: plasmashell:PID, then what that plasmashell mapped of the entry (its two libraries, its catalogue)
    return any(m.startswith("plasmashell:") for m in mo) and any(m.endswith("/org.sparky.stereo.lights.so") for m in mo) \
        and any(m.endswith("/libsparkystereolightsqml.so") for m in mo)


mo = (load(a, "mo.txt") or "").split()
check("act-en: the entry is loaded and took no Portuguese catalogue", entry_loaded(mo) and not any("/pt_BR/" in m for m in mo), " ".join(os.path.basename(m) for m in mo))
b = "act-pt"
check("act-pt: profile Red chosen: red, Red active", lights(sdk(b, "s2-red"), "ff0000") and sdk(b, "s2-red")["active"] == "Red")
check("act-pt: switch off: black", black(sdk(b, "s3-off")))
mo = (load(b, "mo.txt") or "").split()
check("act-pt: the entry is loaded and took its pt_BR catalogue", entry_loaded(mo) and any(m.endswith("/pt_BR/LC_MESSAGES/plasma_applet_org.sparky.stereo.lights.mo") for m in mo), " ".join(mo))
for case in os.listdir(CASES):
    log = os.path.join(CASES, case, "session.log")
    if os.path.exists(log) and re.search(r"(TypeError|ReferenceError).*sparky/stereo/lights", open(log, errors="replace").read()):
        check(case + ": no QML error from the entry", False)
for status, label, detail in results:
    print("%s  %s%s" % (status, label, ("  [" + detail + "]") if detail else ""))
for look in ("act-en/a2-red.png", "act-pt/a2-red.png", "green-en-not-running/popup.png", "green-pt-not-running/popup.png", "green-en-no-server/popup.png", "green-en-absent/login.png",
             "green-en-no-lights/hidden.png", "green-en-no-lights/popup.png"):
    print("LOOK  " + os.path.join(CASES, look))
failed = sum(1 for r in results if r[0] == "FAIL")
print("%d expectations, %d failed" % (len(results), failed))
sys.exit(1 if failed else 0)
