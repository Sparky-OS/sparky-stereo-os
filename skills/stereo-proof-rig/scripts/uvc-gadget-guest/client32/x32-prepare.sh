#!/bin/bash
# The real-driver camera rig (row 682): the folder rows/client32.sh reads in the guest (shared as /sets/x32, never installed):
# pw-raw-client built for i386 against the set's i386 PipeWire, and the i386 packages its runtime needs that the set does
# not carry (libc6:i386 with its loader, and every library PipeWire's three i386 packages depend on, recursively).
# usage: x32-prepare.sh SET OUT
#   SET  a folder with the i386 builds of libpipewire-0.3-0t64, libpipewire-0.3-dev, libpipewire-0.3-modules, libspa-0.2-dev
#        and libspa-0.2-modules (a stage, or build-i386.sh's output)
#   OUT  an empty folder
# Environment: DOCKER_HOST, IMAGE (an i386 Debian image with a compiler and apt sources, for example the i386 builder of
# PipeWire's twins), NAME (the container's name, a lane's prefix), IDS (file for the container's full id), and the apt
# helpers the edition's builds mount (HTTPS_ONLY: https-only-apt.sh; the host's CA bundle).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
SET=$(readlink -f "${1:?set folder}"); OUT=$(readlink -f "${2:?empty output folder}")
mkdir -p "$OUT"
[ -z "$(ls -A "$OUT")" ] || { echo "$OUT is not empty" >&2; exit 2; }
: "${IMAGE:?an i386 image}" "${NAME:?container name}" "${IDS:?file for container ids}" "${HTTPS_ONLY:?https-only-apt.sh}"
status=0
docker run --name "$NAME" --pull=never --ulimit core=1 --cpus 2 --platform linux/386 \
	--mount "type=bind,src=$SET,dst=/set,readonly" --mount "type=bind,src=$OUT,dst=/out" \
	--mount "type=bind,src=$here,dst=/client32,readonly" \
	--mount type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly \
	--mount "type=bind,src=$HTTPS_ONLY,dst=/run/https-only-apt.sh,readonly" \
	-e HOSTID="$(id -u):$(id -g)" "$IMAGE" bash -c '
set -euo pipefail
[ "$(dpkg --print-architecture)" = i386 ] || { echo "not an i386 image" >&2; exit 2; }
sh /run/https-only-apt.sh >/dev/null
apt-get -q update >/dev/null
x=/tmp/pw32; mkdir -p $x
for p in libpipewire-0.3-0t64 libpipewire-0.3-dev libspa-0.2-dev; do dpkg-deb -x /set/${p}_*_i386.deb $x; done
cc -O2 -Wall -Werror -o /out/pw-raw-client /client32/pw-raw-client.c -D_REENTRANT \
	-I$x/usr/include/pipewire-0.3 -I$x/usr/include/spa-0.2 \
	-L$x/usr/lib/i386-linux-gnu -Wl,-rpath-link,$x/usr/lib/i386-linux-gnu -lpipewire-0.3
# the first level: the Depends of the three runtime packages, PipeWire'"'"'s own left out (the set carries them)
first=$(for p in libpipewire-0.3-0t64 libpipewire-0.3-modules libspa-0.2-modules; do dpkg-deb -f /set/${p}_*_i386.deb Depends Pre-Depends; done |
	sed "s/^[A-Za-z-]*: //" | tr "," "\n" | sed "s/|.*//; s/(.*//; s/:any//; s/ //g" | grep -v "^$" | grep -Ev "^(pipewire|libpipewire|libspa|gstreamer1.0-pipewire)" | sort -u)
all=$(apt-cache depends --recurse --no-recommends --no-suggests --no-conflicts --no-breaks --no-replaces --no-enhances \
	libc6 $first | grep -v "^ " | grep -v "^<" | sed "s/:i386$//" | grep -Ev "^(pipewire|libpipewire|libspa)" | sort -u)
cd /out && apt-get -q download $all >/tmp/download.log 2>&1 || { tail -n 20 /tmp/download.log; exit 1; }
ls /out/*.deb | wc -l > /out/packages.count
printf "%s\n" $first > /out/first-level.txt
readelf -h /out/pw-raw-client | grep -E "Class|Machine" | sed "s/^ *//; s/  */ /g" | tr "\n" " " > /out/binary.txt
chown -R "$HOSTID" /out
' || status=$?
docker inspect -f '{{.Id}}' "$NAME" >>"$IDS"
docker rm "$NAME" >/dev/null
[ "$status" = 0 ] || { echo "x32-prepare failed ($status)" >&2; exit 1; }
echo "x32: $(cat "$OUT/binary.txt"); $(cat "$OUT/packages.count") i386 packages ($(du -sh "$OUT" | cut -f1))"
