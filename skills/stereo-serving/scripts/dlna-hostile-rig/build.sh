#!/bin/bash
# The builds the DLNA Throw's rows run on, each in its own container on the rig image, with no network except `eyes`; into
# $RIG_SCRATCH/build2, where dlna-rig/setup.sh lays them over the image (ROWS names which).
#   kpw         KPipeWire from KPW_SRC (a source tree: the edition's kpipewire source with its series applied, e.g.
#               `dpkg-source -x` of the edition's .dsc), prefix /usr, into build2/kpw-install[-OUTN]
#   throw       sparky-stereo-throw from THROW_SRC (its source folder), on build2/kpw-install, prefix /usr, into
#               build2/throw-usr-install[-OUTN]; PATCH, when set, is applied to a copy first (a red that changes one thing)
#   eyes        the test client eyes-client.c, against the edition's libstereo-declare-dev (EDITION_REPO) and Debian's
#               wayland-protocols (fetched, the only build here with a network)
#   tools       the rows' preloads and helpers: fail-open.so, empty-buffers.so, hide-registry.so, page/no-gupnp.so, page's fakeinput
# Each install folder gets BUILT-FROM: the source's git commit (or KPW_LABEL / THROW_LABEL), and "with PATCH" for a patched one.
# Usage: RIG_SCRATCH=DIR DOCKER_HOST=... [RIG_IMAGE=dlna-rig:1] [RIG_PREFIX=dlna-rig] [OUTN=NAME] build.sh WHAT LOG
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
S=${RIG_SCRATCH:?a folder for the runs and the builds}
: "${DOCKER_HOST:?the Docker socket}"
IMAGE=${RIG_IMAGE:-dlna-rig:1}
WHAT=${1:?kpw, throw, eyes or tools}
LOG=${2:?log}
NAME=${RIG_PREFIX:-dlna-rig}-build-$WHAT-$(date -u +%H%M%S)
SUFFIX=${OUTN:+-$OUTN}
mkdir -p "$S/build2"
label() { git -C "$1" rev-parse --short=9 HEAD 2>/dev/null || echo "${2:-unlabelled}"; }
echo "build $WHAT in $NAME, start $(date -u --iso-8601=seconds)" > "$LOG"
RC=0
case $WHAT in
kpw)
    SRC=$(realpath -e "${KPW_SRC:?a KPipeWire source tree}")
    BUILT="$(label "$SRC" "${KPW_LABEL:-}")"
    timeout 1200 docker run --name "$NAME" --pull=never --ulimit core=1 --cpus 4 --network none -e SUFFIX="$SUFFIX" -e BUILT="$BUILT" \
        -v "$SRC":/kpw:ro -v "$S/build2":/out "$IMAGE" bash -c '
      set -e; rm -rf /out/kpw-build$SUFFIX /out/kpw-install$SUFFIX
      cmake -S /kpw -B /out/kpw-build$SUFFIX -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_INSTALL_PREFIX=/usr \
        -DCMAKE_INSTALL_LIBDIR=lib/x86_64-linux-gnu -DBUILD_TESTING=OFF > /out/kpw-configure$SUFFIX.log 2>&1
      ninja -C /out/kpw-build$SUFFIX -j4 > /out/kpw-build$SUFFIX.log 2>&1 || { tail -40 /out/kpw-build$SUFFIX.log; exit 1; }
      DESTDIR=/out/kpw-install$SUFFIX ninja -C /out/kpw-build$SUFFIX install > /dev/null
      echo "$BUILT" > /out/kpw-install$SUFFIX/BUILT-FROM
      sha256sum /out/kpw-install$SUFFIX/usr/lib/x86_64-linux-gnu/libKPipeWireRecord.so.6.7.4
      chown -R '"$(id -u):$(id -g)"' /out/kpw-build$SUFFIX /out/kpw-install$SUFFIX' >> "$LOG" 2>&1 || RC=$?
    ;;
throw)
    SRC=$(realpath -e "${THROW_SRC:?the sparky-stereo-throw source folder}")
    BUILT="$(label "$SRC" "${THROW_LABEL:-}")"
    COPY=$S/build2/throw-src$SUFFIX
    rm -rf "$COPY" && cp -a "$SRC" "$COPY"
    if [ -n "${PATCH:-}" ]; then
        patch -d "$COPY" -p1 < "$PATCH" >> "$LOG" 2>&1 || { echo "the patch does not apply" >> "$LOG"; exit 1; }
        BUILT="$BUILT with $(basename "$PATCH")"
    fi
    timeout 1200 docker run --name "$NAME" --pull=never --ulimit core=1 --cpus 4 --network none -e SUFFIX="$SUFFIX" -e BUILT="$BUILT" \
        -v "$COPY":/throw:ro -v "$S/build2":/out "$IMAGE" bash -c '
      set -e; cp -a /out/kpw-install/. /; ldconfig
      rm -rf /out/throw-build$SUFFIX /out/throw-usr-install$SUFFIX
      cmake -S /throw -B /out/throw-build$SUFFIX -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_INSTALL_PREFIX=/usr \
        -DCMAKE_INSTALL_LIBDIR=lib/x86_64-linux-gnu -DBUILD_TESTING=OFF > /out/throw-configure$SUFFIX.log 2>&1
      ninja -C /out/throw-build$SUFFIX -j4 > /out/throw-build$SUFFIX.log 2>&1 || { grep -E "error" -A3 /out/throw-build$SUFFIX.log | head -40; exit 1; }
      DESTDIR=/out/throw-usr-install$SUFFIX ninja -C /out/throw-build$SUFFIX install > /dev/null
      echo "$BUILT" > /out/throw-usr-install$SUFFIX/BUILT-FROM
      sha256sum /out/throw-usr-install$SUFFIX/usr/lib/x86_64-linux-gnu/libexec/sparky-stereo-throwd
      chown -R '"$(id -u):$(id -g)"' /out/throw-build$SUFFIX /out/throw-usr-install$SUFFIX' >> "$LOG" 2>&1 || RC=$?
    ;;
eyes)
    REPO=$(realpath -e "${EDITION_REPO:?a copy of the published package tree of the edition}")
    EXTRA=()
    [ -z "${HTTPS_ONLY_APT:-}" ] || EXTRA+=(-v /etc/ssl/certs/ca-certificates.crt:/run/host-ca.crt:ro -v "$(realpath -e "$HTTPS_ONLY_APT")":/run/https-only-apt.sh:ro)
    timeout 900 docker run --name "$NAME" --pull=never --ulimit core=1 --cpus 2 "${EXTRA[@]}" -v "$REPO":/repo:ro \
        -v "$HERE/eyes-client.c":/src/eyes-client.c:ro -v "$S/build2":/out "$IMAGE" bash -c '
      set -e
      [ ! -f /run/https-only-apt.sh ] || sh /run/https-only-apt.sh
      export DEBIAN_FRONTEND=noninteractive
      apt-get update > /dev/null; apt-get -y --no-install-recommends install wayland-protocols libstereo-declare-dev > /dev/null
      dpkg-query -W wayland-protocols libstereo-declare-dev
      mkdir -p /tmp/e && cd /tmp/e
      P=/usr/share/wayland-protocols
      wayland-scanner client-header $P/stable/xdg-shell/xdg-shell.xml xdg-shell-client.h
      wayland-scanner private-code $P/stable/xdg-shell/xdg-shell.xml xdg-shell.c
      wayland-scanner client-header $P/stable/viewporter/viewporter.xml viewporter-client.h
      wayland-scanner private-code $P/stable/viewporter/viewporter.xml viewporter.c
      gcc -O2 -Wall -Wextra -I. /src/eyes-client.c xdg-shell.c viewporter.c -o /out/eyes-client $(pkg-config --cflags --libs stereo-declare wayland-client)
      sha256sum /out/eyes-client; chown '"$(id -u):$(id -g)"' /out/eyes-client' >> "$LOG" 2>&1 || RC=$?
    ;;
tools)
    timeout 600 docker run --name "$NAME" --pull=never --ulimit core=1 --cpus 2 --network none -v "$HERE":/src:ro -v "$S/build2":/out "$IMAGE" bash -c '
      set -e
      gcc -O2 -Wall -Wextra -shared -fPIC /src/fail-open.c -o /out/fail-open.so -ldl $(pkg-config --cflags --libs libavcodec libavfilter)
      gcc -O2 -Wall -shared -fPIC /src/empty-buffers.c -o /out/empty-buffers.so -ldl $(pkg-config --cflags --libs libpipewire-0.3)
      g++ -std=c++20 -shared -fPIC /src/dlna-rig/write-fault.cpp -o /out/write-fault.so -ldl $(pkg-config --cflags --libs Qt6Network libavformat)
      gcc -O2 -Wall -Wextra -shared -fPIC /src/hide-registry.c -o /out/hide-registry.so -ldl -lpthread $(pkg-config --cflags --libs wayland-client)
      gcc -O2 -Wall -shared -fPIC /src/page/no-gupnp.c -o /out/no-gupnp.so
      mkdir -p /tmp/f && cd /tmp/f
      wayland-scanner client-header /src/page/fake-input.xml fake-input-client-protocol.h
      wayland-scanner private-code /src/page/fake-input.xml fake-input-protocol.c
      cc -O2 -Wall -I. -o /out/fakeinput /src/page/fakeinput.c fake-input-protocol.c -lwayland-client -lm
      sha256sum /out/fail-open.so /out/empty-buffers.so /out/write-fault.so /out/hide-registry.so /out/no-gupnp.so /out/fakeinput
      chown '"$(id -u):$(id -g)"' /out/fail-open.so /out/empty-buffers.so /out/write-fault.so /out/hide-registry.so /out/no-gupnp.so /out/fakeinput' >> "$LOG" 2>&1 || RC=$?
    ;;
*)
    echo "unknown build $WHAT" >> "$LOG"; RC=2
    ;;
esac
if [ -n "${RIG_DIR:-}" ]; then docker inspect -f '{{.Id}}' "$NAME" >> "$RIG_DIR/.container-ids"; fi
docker rm "$NAME" > /dev/null 2>&1
echo "build $WHAT exit $RC, end $(date -u --iso-8601=seconds)" >> "$LOG"
exit $RC
