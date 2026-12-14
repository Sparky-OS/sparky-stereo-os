#!/bin/bash
# SPDX-License-Identifier: MIT
# run.sh: inside a container on NVIDIA's own OpenGL: build qtstereo, start KWin with Xwayland, run it on xcb with and
# without StereoBuffers, and count the stereo-capable GLX framebuffer configurations Xwayland's NVIDIA GLX lists.
set -u
export LANG=C.UTF-8 HOME=$(mktemp -d) XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 "$XDG_RUNTIME_DIR"
g++ -O1 -fPIC -o "$HOME/qtstereo" /rig/qtstereo/qtstereo.cpp $(pkg-config --cflags --libs Qt6OpenGLWidgets Qt6Widgets Qt6OpenGL Qt6Gui Qt6Core) 2> "$OUT/build.txt" || { echo "build failed"; exit 1; }
KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 kwin_wayland --virtual --xwayland --socket=w --width 1920 --height 1080 > "$OUT/kwin.log" 2>&1 &
for i in $(seq 1 80); do [ -S /tmp/.X11-unix/X0 ] && break; sleep 0.25; done; sleep 1
export DISPLAY=:0 WAYLAND_DISPLAY=w QT_QPA_PLATFORM=xcb
glxinfo > "$OUT/glxinfo-full.txt" 2>&1
for s in 0 1; do STEREO=$s timeout 20 "$HOME/qtstereo" > "$OUT/qtstereo-$s.txt" 2>&1; echo "exit $?" >> "$OUT/qtstereo-$s.txt"; done
kill %1
