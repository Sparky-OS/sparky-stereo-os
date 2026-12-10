#!/usr/bin/env python3
"""analyse-later.py ROWS OXYGEN: the rows of rows-later.sh (later.sh) read again on the host. For each row and each step
(at login, after the second output, after the new activity): every desktop of the current activity with its screen, the
output it stands on (Plasma's screen N is the output of priority N + 1, from outputs-*.json), its wallpaper type and
the type's settings; then each output's capture measured by eye-compare.py against the default picture (OXYGEN: a folder
with images/1920x1080.png, the flat copy, and the pair sparkyos-oxygen-3d.pns), and the mean colour of the strips left
and right of a 1440x1080 picture and of its middle (red strips: an account's own picture "Scaled, keep proportions" on
its red background)."""
import json, os, re, subprocess, sys
from PIL import Image

rows, oxy = sys.argv[1], sys.argv[2]
here = os.path.dirname(os.path.abspath(__file__))
LINE = re.compile(r"([* ])([0-9a-f-]{36}) id=(\d+) screen=(-?\d+) type=(\S+) arrangement=(\S*) wallpaper\[([^\]]*)\]")


def read(p):
    try:
        return open(p).read().strip()
    except OSError:
        return ""


def desks(path):
    return [dict(current=m[0] == "*", activity=m[1], id=int(m[2]), screen=int(m[3]), type=m[4], arrangement=m[5],
                 settings=m[6]) for m in LINE.findall(read(path))]


def outputs(path):
    try:
        d = json.load(open(path))
    except (OSError, ValueError):
        return {}
    return {o["name"]: o.get("priority", 0) - 1 for o in d["outputs"] if o["enabled"]}


def mean(im, box):
    return tuple(im.crop(box).resize((1, 1), Image.BOX).getpixel((0, 0))[:3])


def measure(cap):
    im = Image.open(cap).convert("RGB")
    w, h = im.size
    ew = w // 2 if w == 3840 else w
    out = []
    for f in ("images/1920x1080.png", "sparkyos-oxygen-3d.pns"):
        r = subprocess.run([sys.executable, "-I", os.path.join(here, "eye-compare.py"), cap, str(ew), os.path.join(oxy, f)],
                           capture_output=True, text=True)
        out.append("against %s: %s" % (f, (r.stdout.strip().splitlines() or [r.stderr.strip()])[-1][:300]))
    for e in range(w // ew):
        x0 = e * ew
        out.append("eye %d: left strip %s, middle %s, right strip %s" % (e, mean(im, (x0 + 20, 100, x0 + 220, h - 100)),
                   mean(im, (x0 + 760, 300, x0 + 1160, 700)), mean(im, (x0 + ew - 220, 100, x0 + ew - 20, h - 100))))
    return out


for name in sorted(os.listdir(rows)):
    d = os.path.join(rows, name)
    if not os.path.isdir(d):
        continue
    print("==", name, "exit", read(os.path.join(d, "exit.txt")) or "-")
    print("  marks:", " | ".join(l.split(" ", 1)[1] for l in read(os.path.join(d, "marks.txt")).splitlines() if " " in l))
    for step, dfile, ofile, prefix in (("at login", "desktops-at-login.txt", "outputs-at-login.json", None),
                                       ("after the second output", "desktops-after-output.txt", "outputs-after-enable.json", "capture-output-"),
                                       ("after the new activity", "desktops-after-activity.txt", "outputs-after-enable.json", "capture-activity-")):
        ds = [x for x in desks(os.path.join(d, dfile)) if x["current"]]
        if not ds:
            continue
        screens = outputs(os.path.join(d, ofile))
        by_screen = {v: k for k, v in screens.items()}
        print("  %s:" % step)
        for x in ds:
            print("    desktop %d on screen %d (%s): %s, arrangement %s, settings [%s]" % (
                x["id"], x["screen"], by_screen.get(x["screen"], "-"), x["type"], x["arrangement"] or "-", x["settings"]))
        if prefix:
            for o in sorted(screens):
                cap = os.path.join(d, prefix + o + ".png")
                if os.path.exists(cap):
                    on = [x["id"] for x in ds if x["screen"] == screens[o]]
                    print("    capture of %s (desktop %s):" % (o, ",".join(map(str, on)) or "-"))
                    for line in measure(cap):
                        print("      " + line)
