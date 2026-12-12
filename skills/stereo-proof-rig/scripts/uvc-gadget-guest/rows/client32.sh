#!/bin/bash
# Row 682, continuation 8: a 32-bit program takes the camera through PipeWire's 32-bit library. The guest is an amd64 system;
# the 32-bit client (client32/pw-raw-client.c, built for i386) runs with the set's i386 PipeWire twins and their i386 runtime
# unpacked under /opt/x32 (never installed: the amd64 system is left as it is) and its own loader, in the never state (the
# camera at MJPG 2592x1944 at 15). It takes only uncompressed video, so it must be given the session's size and rate,
# decoded by the camera's node in the 64-bit service: the i386 twins carry no FFmpeg converter of their own.
# Needs the x32 folder (client32/x32-prepare.sh) shared as /sets/x32, and a set with i386 PipeWire packages (the last such
# set of the boot: c8 or c9).
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
X=/sets/x32
# the set whose i386 twins run the client: the last set of the boot that has them
TW=$(for s in $(tac /results/set.list 2>/dev/null); do ls /sets/"$s"/libspa-0.2-modules_*_i386.deb >/dev/null 2>&1 && { echo /sets/"$s"; break; }; done)
[ -n "$TW" ] || TW=/sets/c8
[ -x "$X/pw-raw-client" ] || { gap client32 "no 32-bit client in /sets/x32 (client32/x32-prepare.sh makes it)"; exit 0; }
R=/opt/x32
rm -rf "$R"; mkdir -p "$R"
n=0
for d in "$X"/*_i386.deb "$TW"/libpipewire-0.3-0t64_*_i386.deb "$TW"/libpipewire-0.3-modules_*_i386.deb \
	"$TW"/libspa-0.2-modules_*_i386.deb; do
	[ -e "$d" ] || continue
	dpkg-deb -x "$d" "$R" && n=$((n + 1))
done
spa=$(dpkg-deb -f "$TW"/libspa-0.2-modules_*_i386.deb Version 2>/dev/null)
avdeps=$(dpkg-deb -f "$TW"/libspa-0.2-modules_*_i386.deb Depends 2>/dev/null | tr ',' '\n' | grep -c 'libav\|libsw')
echo "unpacked $n i386 packages into $R; libspa-0.2-modules:i386 $spa, $avdeps FFmpeg dependencies"
ld=$(ls "$R"/usr/lib/i386-linux-gnu/ld-linux.so.2 "$R"/lib/ld-linux.so.2 "$R"/lib/i386-linux-gnu/ld-linux.so.2 2>/dev/null | head -n1)
[ -n "$ld" ] || { gap client32 "no i386 loader among the unpacked packages"; exit 0; }
libs="$R/usr/lib/i386-linux-gnu:$R/lib/i386-linux-gnu"
state never >/dev/null
mark c32
out=$(P env SPA_PLUGIN_DIR="$R/usr/lib/i386-linux-gnu/spa-0.2" PIPEWIRE_MODULE_DIR="$R/usr/lib/i386-linux-gnu/pipewire-0.3" \
	timeout 40 "$ld" --library-path "$libs" "$X/pw-raw-client" "$CAM" 20 30 2>/tmp/client32.err)
rc=$?
got=$(committed c32)
fmt=$(echo "$out" | grep '^format' | head -n1)
cut=$(grep -ciE 'error|fail' /tmp/client32.err)
echo "client: $(echo "$out" | tr '\n' ' '); exit $rc; stderr: $(head -c 300 /tmp/client32.err | tr '\n' ' ')"
echo "binary: $(cat "$X/binary.txt" 2>/dev/null)"
[ "$rc" = 0 ] && [ "$got" = "MJPG 2592x1944 15" ] && echo "$fmt" | grep -q ' 2592x1944 15/1$'
row client32-raw-only $? "a 32-bit raw-only client got [$fmt]; the camera streamed [$got] (session [MJPG 2592x1944 15]); exit $rc; $cut error lines"
[ "$avdeps" = 0 ]
row client32-no-ffmpeg-i386 $? "libspa-0.2-modules:i386 $spa has $avdeps FFmpeg dependencies"
