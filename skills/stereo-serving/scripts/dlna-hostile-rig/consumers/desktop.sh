#!/bin/bash
# Inside the container, as root: the test picture and the frame trace built, a system bus, then the person's session as
# uid 1000 (session.sh).
set -eu
mkdir /out /tmp/home /tmp/run
# what the run needs, said in words when the image lacks it (an image not made by image.sh, or made from another rig image)
need="krdpserver spectacle xfreerdp Xvfb kwin_wayland pipewire wireplumber kscreen-doctor ffmpeg ffprobe openssl dbus-daemon dbus-run-session setpriv g++ gcc pkg-config python3"
[ -z "${GDB:-}" ] || need="$need gdb"
missing=$(for p in $need; do command -v "$p" > /dev/null || printf ' %s' "$p"; done)
if [ -n "$missing" ]; then
  echo "FAIL the image lacks the program(s)$missing: make it with consumers/image.sh from the rig image (README, The other programs on the same KPipeWire)"
  exit 3
fi
if ! dpkg-query -W krdp kde-spectacle libkpipewirerecord6 freerdp-x11 kwin-wayland > /out/packages 2> /out/packages.err; then
  echo "FAIL the image lacks a package the run names: $(tr '\n' ' ' < /out/packages.err)"
  exit 3
fi
sha256sum /usr/bin/{krdpserver,spectacle,xfreerdp} /usr/lib/x86_64-linux-gnu/libKPipeWireRecord.so.6.* >> /out/packages
getent passwd 1000 > /dev/null || useradd -u 1000 -M -d /tmp/home person
chown 1000:1000 /out /tmp/home /tmp/run
chmod 700 /tmp/run
g++ -std=c++20 -fPIC /test/surface.cpp -o /tmp/surface $(pkg-config --libs --cflags Qt6Widgets)
gcc -shared -fPIC /test/trace.c -o /tmp/trace.so -ldl
[ -z "${HOLD:-}" ] || gcc -O2 /test/hold-sessions.c -o /tmp/hold-sessions $(pkg-config --libs --cflags libavcodec libavutil)
[ -z "${FAIL_OPEN:-}" ] && [ "$1" != midway ] || gcc -shared -fPIC -O2 /fail-open.c -o /tmp/fail-open.so -ldl $(pkg-config --cflags --libs libavcodec libavfilter)
mkdir -p /run/dbus
dbus-daemon --system --fork
# the groups that own the card's nodes, as the container sees them
groups=$(stat -c %g /dev/dri/card* /dev/dri/renderD* 2> /dev/null | sort -un | paste -sd,)
echo "card groups: $groups" >> /out/packages
exec setpriv --reuid=1000 --regid=1000 --groups="$groups" env HOME=/tmp/home LANG=C.UTF-8 XDG_RUNTIME_DIR=/tmp/run GDB="${GDB:-}" CONVERSION="${CONVERSION:-}" FAIL_OPEN="${FAIL_OPEN:-}" FAIL_OPEN_EVERY="${FAIL_OPEN_EVERY:-}" ENCODER="${ENCODER:-}" LEAVE_AT="${LEAVE_AT:-}" STOP_WAIT="${STOP_WAIT:-}" RECORD_S="${RECORD_S:-}" TERM_AT="${TERM_AT:-}" END_WITHIN="${END_WITHIN:-}" CLOSE="${CLOSE:-}" CARD="${CARD:-}" HOLD="${HOLD:-}" PANEL="${PANEL:-}" dbus-run-session -- bash /test/session.sh "$1"
