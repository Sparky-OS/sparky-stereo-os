#!/usr/bin/python3
"""Read the page's own report (kcm-page-report.so) in the guest (row 687 milestone 2).
  page_read.py wait REPORT TEXT SECONDS   exit 0 once a visible item shows TEXT (prefix match), 1 at the time limit
  page_read.py row REPORT LABEL           the row whose form label starts with LABEL: the label, its slider, spin box
                                          and help button (tooltip), as one JSON line
  page_read.py button REPORT ROLE         the centre of the dialog's push button of that QDialogButtonBox role
  page_read.py labels REPORT              every form label (a text ending in a colon) on the page, one per line"""
import json, sys, time

def load(path):
    for _ in range(20):
        try:
            return json.load(open(path))
        except (OSError, ValueError):
            time.sleep(0.2)
    return {"items": [], "buttons": []}

def centre(r):
    return r[0] + r[2] // 2, r[1] + r[3] // 2

cmd, path = sys.argv[1], sys.argv[2]
if cmd == "wait":
    text, limit = sys.argv[3], float(sys.argv[4])
    end = time.time() + limit
    while time.time() < end:
        if any(i.get("text", "").startswith(text) for i in load(path)["items"]):
            sys.exit(0)
        time.sleep(0.3)
    sys.exit(1)
items = load(path)["items"]
if cmd == "row":
    label = next((i for i in items if i.get("text", "").startswith(sys.argv[3])), None)
    if not label:
        print(json.dumps({"label": None}))
        sys.exit(1)
    ly = label["rect"][1] + label["rect"][3] / 2
    def near(pred):
        cands = [i for i in items if pred(i) and i["rect"][0] > label["rect"][0] and abs(i["rect"][1] + i["rect"][3] / 2 - ly) < 30]
        return min(cands, key=lambda i: abs(i["rect"][1] + i["rect"][3] / 2 - ly)) if cands else None
    spin = near(lambda i: "value" in i and "Spin" in i["cls"])
    slider = near(lambda i: "value" in i and "Slider" in i["cls"])
    tip = near(lambda i: "toolTip" in i)
    print(json.dumps({"label": label, "spin": spin, "slider": slider, "tip": tip}, ensure_ascii=False))
elif cmd == "button":
    role = int(sys.argv[3])
    b = next((b for b in load(path)["buttons"] if b["role"] == role and b["enabled"]), None)
    if not b:
        sys.exit(1)
    print("%d,%d" % centre(b["rect"]))
elif cmd == "labels":
    for i in items:
        t = i.get("text", "")
        if t.rstrip().endswith((":", "：")) and "Heading" in i["cls"]:
            print(t)
