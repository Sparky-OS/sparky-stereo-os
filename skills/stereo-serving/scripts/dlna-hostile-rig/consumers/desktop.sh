#!/bin/bash
# Inside the container, as root: the test picture and the frame trace built, a system bus, then the person's session as
# uid 1000 (session.sh).
set -eu
mkdir /out /tmp/home /tmp/run
dpkg-query -W krdp kde-spectacle libkpipewirerecord6 freerdp-x11 kwin-wayland > /out/packages
sha256sum /usr/bin/{krdpserver,spectacle,xfreerdp} /usr/lib/x86_64-linux-gnu/libKPipeWireRecord.so.6.* >> /out/packages
getent passwd 1000 > /dev/null || useradd -u 1000 -M -d /tmp/home person
chown 1000:1000 /out /tmp/home /tmp/run
chmod 700 /tmp/run
g++ -std=c++20 -fPIC /test/surface.cpp -o /tmp/surface $(pkg-config --libs --cflags Qt6Widgets)
gcc -shared -fPIC /test/trace.c -o /tmp/trace.so -ldl
mkdir -p /run/dbus
dbus-daemon --system --fork
# the groups that own the card's nodes, as the container sees them
groups=$(stat -c %g /dev/dri/card* /dev/dri/renderD* | sort -un | paste -sd,)
echo "card groups: $groups" >> /out/packages
exec setpriv --reuid=1000 --regid=1000 --groups="$groups" env HOME=/tmp/home LANG=C.UTF-8 XDG_RUNTIME_DIR=/tmp/run GDB="${GDB:-}" dbus-run-session -- bash /test/session.sh "$1"
