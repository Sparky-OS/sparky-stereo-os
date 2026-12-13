#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""weathercfg.py APPLETSRC [APPLET_ID KEY]: every Weather Report's WeatherStation settings in a Plasma applets file, one
line per widget ("ID containment KEY=VALUE ..."); with APPLET_ID and KEY, only that value (empty when unset)."""
import re
import sys

widgets, group = {}, None
for line in open(sys.argv[1], encoding="utf-8"):
    line = line.rstrip("\n")
    if line.startswith("["):
        group = line
        continue
    m = re.fullmatch(r"((?:\[Containments\]\[\d+\])(?:\[Applets\]\[\d+\])*)\[Applets\]\[(\d+)\]", group or "")
    if m and line == "plugin=org.kde.plasma.weather":
        widgets.setdefault(m.group(2), {"containment": re.findall(r"\[Containments\]\[(\d+)\]", m.group(1))[0]})
    m = re.fullmatch(r".*\[Applets\]\[(\d+)\]\[Configuration\]\[WeatherStation\]", group or "")
    if m and "=" in line:
        key, value = line.split("=", 1)
        widgets.setdefault(m.group(1), {})[key] = value
if len(sys.argv) > 3:
    print(widgets.get(sys.argv[2], {}).get(sys.argv[3], ""))
else:
    for wid, values in sorted(widgets.items(), key=lambda kv: int(kv[0])):
        print(wid, " ".join(f"{k}={v}" for k, v in values.items()))
