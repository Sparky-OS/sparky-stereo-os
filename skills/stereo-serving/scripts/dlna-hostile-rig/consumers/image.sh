#!/bin/bash
# The image for the other programs on the same KPipeWire: KRdp's server, Spectacle, a FreeRDP client, Xvfb and gdb, on the
# rig image (rig-image.sh). A KRdp package and a folder of KPipeWire packages can be given to install over what the image
# has, so one image is made per KPipeWire generation under test; a folder of debug packages (dbgsym) makes the backtrace's
# frames readable. The rig image's own sources are used: Debian testing and deb-multimedia (over HTTPS when HTTPS_ONLY_APT
# is given) and the edition's published tree, mounted at /repo as rig-image.sh mounted it.
# Usage: FROM=dlna-rig:1 TAG=dlna-rig-consumers:20 EDITION_REPO=DIR [KRDP_DEB=FILE] [KPIPEWIRE_DIR=DIR] [DEBUG_DIR=DIR]
#        [HTTPS_ONLY_APT=FILE] [APT_OPTIONS='-o Acquire::ForceIPv4=true'] [RIG_PREFIX=dlna-rig] [RIG_DIR=DIR] DOCKER_HOST=... image.sh
# RIG_DIR, as for run.sh: the container's id goes to $RIG_DIR/.container-ids.
set -euo pipefail
: "${DOCKER_HOST:?the Docker socket}"
FROM=${FROM:?the rig image}
TAG=${TAG:?the image to make}
NAME=${RIG_PREFIX:-dlna-rig}-consumers-image
ARGS=(-v "$(realpath -e "${EDITION_REPO:?the published tree of the edition, as for rig-image.sh}")":/repo:ro)
[ -z "${KRDP_DEB:-}" ] || ARGS+=(-v "$(realpath -e "$KRDP_DEB")":/in/krdp.deb:ro)
[ -z "${KPIPEWIRE_DIR:-}" ] || ARGS+=(-v "$(realpath -e "$KPIPEWIRE_DIR")":/in/kpipewire:ro)
[ -z "${DEBUG_DIR:-}" ] || ARGS+=(-v "$(realpath -e "$DEBUG_DIR")":/in/debug:ro)
[ -z "${HTTPS_ONLY_APT:-}" ] || ARGS+=(-v /etc/ssl/certs/ca-certificates.crt:/run/host-ca.crt:ro -v "$(realpath -e "$HTTPS_ONLY_APT")":/run/https-only-apt.sh:ro)
[ ! -f /usr/share/keyrings/deb-multimedia-keyring.pgp ] || ARGS+=(-v /usr/share/keyrings/deb-multimedia-keyring.pgp:/usr/share/keyrings/deb-multimedia-keyring.pgp:ro)
RC=0
timeout 900 docker run --name "$NAME" --pull=never --ulimit core=1 --cpus 3 -e APT_OPTIONS="${APT_OPTIONS:-}" "${ARGS[@]}" "$FROM" bash -ec '
[ ! -f /run/https-only-apt.sh ] || sh /run/https-only-apt.sh
export DEBIAN_FRONTEND=noninteractive
apt-get $APT_OPTIONS -o APT::Update::Error-Mode=any update
want="kde-spectacle freerdp3-dev freerdp-x11 xvfb x11-utils gdb"
[ ! -f /in/krdp.deb ] && want="$want krdp" || want="$want /in/krdp.deb"
apt-get $APT_OPTIONS --no-install-recommends --no-remove -y install $want
# every package of the generation, so its development files and debug files move with the libraries (exact versions)
if [ -d /in/kpipewire ]; then dpkg -i /in/kpipewire/*.deb; fi
if [ -d /in/debug ]; then dpkg -i /in/debug/*.deb; fi
dpkg-query -W krdp kde-spectacle libkpipewirerecord6 freerdp-x11 gdb
apt-get clean
rm -rf /var/lib/apt/lists/*' || RC=$?
if [ "$RC" -eq 0 ]; then docker commit "$NAME" "$TAG" > /dev/null; fi
[ -z "${RIG_DIR:-}" ] || docker inspect -f '{{.Id}}' "$NAME" >> "$RIG_DIR/.container-ids"
docker rm "$NAME" > /dev/null
exit "$RC"
