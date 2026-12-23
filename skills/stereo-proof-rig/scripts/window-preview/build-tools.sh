#!/bin/sh
# SPDX-License-Identifier: MIT
# build-tools.sh OUT (row 1309): inside an image of the rig's Debian with gcc, pkgconf, libwayland-dev, wayland-protocols,
# libstereo-declare-dev, libpipewire-0.3-dev and plasma-wayland-protocols, build the rig's programs into OUT: fakeinput
# (../fakeinput.c), wpclient (with --name and --animate), output-frame (one frame, or a burst with FRAMES and BURST_MS),
# hide-stereo.so and refuse-shim.so (preloaded into plasmashell), wlcount.so (preloaded into kwin_wayland: the objects of
# every client, counted on the compositor's side; it needs libwayland-dev's wayland-server) and wp1309-shim.so (the
# frame-path faults: no DMA-BUF, a read-back that fails), c3-shim.so (a missing Qt interface, a dead connection, buffers the
# compositor keeps) and pwoffer.so (the formats each stream offers). winrec is built with CMake against a KPipeWire build tree:
# cmake -S winrec -B OUT/winrec -DKPW_SRC=KPIPEWIRE_SOURCE -DKPW_BUILD=KPIPEWIRE_BUILD && cmake --build OUT/winrec
set -e
out=$1; here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$out"; cd "$out"
P=/usr/share/wayland-protocols
wayland-scanner client-header "$here/../fake-input.xml" fake-input-client-protocol.h
wayland-scanner private-code "$here/../fake-input.xml" fake-input-protocol.c
cc -O2 -I. -o fakeinput "$here/../fakeinput.c" fake-input-protocol.c -lwayland-client -lm
wayland-scanner client-header $P/stable/xdg-shell/xdg-shell.xml xdg-shell-client.h
wayland-scanner private-code $P/stable/xdg-shell/xdg-shell.xml xdg-shell.c
wayland-scanner client-header $P/stable/viewporter/viewporter.xml viewporter-client.h
wayland-scanner private-code $P/stable/viewporter/viewporter.xml viewporter.c
# shellcheck disable=SC2046
cc -O2 -Wall -I. -o wpclient "$here/wpclient.c" xdg-shell.c viewporter.c $(pkg-config --cflags --libs stereo-declare wayland-client)
xml=/usr/share/plasma-wayland-protocols/zkde-screencast-unstable-v1.xml
wayland-scanner client-header "$xml" zkde-screencast-unstable-v1-client-protocol.h
wayland-scanner private-code "$xml" zkde-screencast-unstable-v1-protocol.c
# shellcheck disable=SC2046
cc -O2 -Wall -Wextra -I. -o output-frame "$here/output-frame.c" zkde-screencast-unstable-v1-protocol.c $(pkg-config --cflags --libs wayland-client libpipewire-0.3)
# shellcheck disable=SC2046
cc -O2 -Wall -shared -fPIC "$here/hide-stereo.c" -o hide-stereo.so -ldl $(pkg-config --cflags --libs wayland-client)
# shellcheck disable=SC2046
cc -O2 -Wall -shared -fPIC "$here/../refuse-shim.c" -o refuse-shim.so -ldl $(pkg-config --cflags --libs stereo-declare wayland-client)
# shellcheck disable=SC2046
cc -O2 -Wall -Wextra -shared -fPIC -o wlcount.so "$here/wlcount.c" $(pkg-config --cflags --libs wayland-server) -ldl
cc -O2 -Wall -Wextra -shared -fPIC -o wp1309-shim.so "$here/wp1309-shim.c" -ldl
# shellcheck disable=SC2046
c++ -std=c++20 -O2 -Wall -fPIC -shared -o c3-shim.so "$here/c3-shim.cpp" $(pkg-config --cflags Qt6Core) -ldl
# shellcheck disable=SC2046
cc -O2 -Wall -shared -fPIC -o pwoffer.so "$here/pwoffer.c" $(pkg-config --cflags libpipewire-0.3) -ldl
echo built
