#!/bin/bash
# The real-driver camera rig (row 682): build the user-space rig's Qt probes in the guest, against the installed Qt and KDE
# Frameworks (qt-probe: a Qt Multimedia program asking for no mode or its own; kcm-probe: the Camera page's engine).
set -e
B=/var/lib/rig/probes
mkdir -p "$B"
cmake -S /kit/virtual-camera/controls/probes -B "$B" -G Ninja >"$B/cmake.log" 2>&1 || { tail -n 20 "$B/cmake.log"; exit 1; }
ninja -C "$B" -j4 >"$B/ninja.log" 2>&1 || { tail -n 30 "$B/ninja.log"; exit 1; }
chmod -R a+rX "$B"
ls -la "$B/qt-probe" "$B/kcm-probe"
