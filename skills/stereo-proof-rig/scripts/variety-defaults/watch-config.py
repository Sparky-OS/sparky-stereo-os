#!/usr/bin/python3
"""watch-config.py FILE OUT: every write of a Plasma desktop file (its size or modification time changes, read every
50 ms), with the wall time and, for each containment's wallpaper General group, the keys that say which picture it shows
(Image, PreviewImage, Enable3D, KeepFlatPicture, FillMode). Runs until killed; OUT is flushed at every line."""
import os
import re
import sys
import time

path, out = sys.argv[1], open(sys.argv[2], "w", buffering=1)
KEYS = ("Image", "PreviewImage", "Enable3D", "KeepFlatPicture", "FillMode")


def summary(text):
    found, group = [], None
    for line in text.splitlines():
        if line.startswith("["):
            m = re.match(r"\[Containments\]\[(\d+)\]\[Wallpaper\]\[([^\]]+)\]\[General\]$", line)
            group = m.groups() if m else None
        elif group and "=" in line:
            key, value = line.split("=", 1)
            if key in KEYS:
                found.append("%s/%s %s=%s" % (group[0], group[1], key, value))
    return "; ".join(found)


last = None
while True:
    try:
        st = os.stat(path)
        sig = (st.st_mtime_ns, st.st_size, st.st_ino)
        if sig != last:
            last = sig
            with open(path, errors="replace") as f:
                text = f.read()
            out.write("%.3f inode=%d %s\n" % (time.time(), st.st_ino, summary(text)))
    except FileNotFoundError:
        pass
    time.sleep(0.05)
