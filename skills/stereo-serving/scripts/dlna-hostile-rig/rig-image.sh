#!/bin/bash
# The rig image of the DLNA Throw's container proof: Debian testing with the edition's packages first (Stereo KWin and
# kscreen-doctor, PipeWire and WirePlumber, KPipeWire, the Throw as published), the software renderer gmediarender and the
# GStreamer decoders it plays with, tcpdump and FFmpeg for reading the stream back, GSSDP and GUPnP, the build dependencies of
# the Throw and of KPipeWire (the rig builds both), and for the page's rows Plasma's Qt Quick style and icons, the
# accessibility bus and its Python reading, and Python's GI, NumPy and Pillow (KWin's screenshots).
# The edition's packages come from a copy of its published package tree, mounted read-only and ranked first; Debian testing
# and deb-multimedia over HTTPS. Any source a package adds is removed before the image is saved.
# Usage: EDITION_REPO=DIR [BASE_IMAGE=debian:testing] [RIG_IMAGE=dlna-rig:1] [RIG_PREFIX=dlna-rig] [HTTPS_ONLY_APT=FILE]
#        DOCKER_HOST=... rig-image.sh LOG
#   EDITION_REPO     the edition's published tree (dists/, pool/, sparky-stereo-repo.asc), suite mashtabba
#   HTTPS_ONLY_APT   a script run first in the container (the edition's tools/https-only-apt.sh turns every source to HTTPS)
set -euo pipefail
LOG=${1:?log file}
EDITION_REPO=$(realpath -e "${EDITION_REPO:?a copy of the published package tree of the edition}")
BASE_IMAGE=${BASE_IMAGE:-debian:testing}
RIG_IMAGE=${RIG_IMAGE:-dlna-rig:1}
NAME=${RIG_PREFIX:-dlna-rig}-image
: "${DOCKER_HOST:?the Docker socket}"
EXTRA=()
[ -z "${HTTPS_ONLY_APT:-}" ] || EXTRA+=(-v /etc/ssl/certs/ca-certificates.crt:/run/host-ca.crt:ro -v "$(realpath -e "$HTTPS_ONLY_APT")":/run/https-only-apt.sh:ro)
[ ! -f /usr/share/keyrings/deb-multimedia-keyring.pgp ] || EXTRA+=(-v /usr/share/keyrings/deb-multimedia-keyring.pgp:/usr/share/keyrings/deb-multimedia-keyring.pgp:ro)
RC=0
docker run --name "$NAME" --pull=never --ulimit core=1 --cpus 4 --platform linux/amd64 "${EXTRA[@]}" -v "$EDITION_REPO":/repo:ro \
    "$BASE_IMAGE" timeout 4000 bash -c '
  set -e
  [ ! -f /run/https-only-apt.sh ] || sh /run/https-only-apt.sh
  export DEBIAN_FRONTEND=noninteractive
  cp /repo/sparky-stereo-repo.asc /usr/share/keyrings/sparky-stereo-edition.asc
  printf "deb [signed-by=/usr/share/keyrings/sparky-stereo-edition.asc] file:/repo mashtabba main\n" > /etc/apt/sources.list.d/edition.list
  [ ! -f /usr/share/keyrings/deb-multimedia-keyring.pgp ] || printf "deb [signed-by=/usr/share/keyrings/deb-multimedia-keyring.pgp] https://www.deb-multimedia.org forky main non-free\n" > /etc/apt/sources.list.d/multimedia.list
  printf "Package: *\nPin: origin \"\"\nPin-Priority: 1001\n" > /etc/apt/preferences.d/edition
  apt-get update
  apt-get -y --no-install-recommends install kwin-wayland libkscreen-bin pipewire pipewire-bin wireplumber libspa-0.2-modules \
    dbus dbus-bin libkpipewire6 libkpipewirerecord6 qt6-wayland sparky-stereo-throw gmediarender \
    gstreamer1.0-plugins-base gstreamer1.0-plugins-good gstreamer1.0-plugins-bad gstreamer1.0-libav \
    tcpdump ffmpeg iproute2 procps python3 libgl1-mesa-dri mesa-vulkan-drivers avahi-daemon openssl \
    build-essential cmake extra-cmake-modules ninja-build pkgconf gettext dpkg-dev fakeroot \
    libgupnp-1.6-dev libgssdp-1.6-dev wayland-protocols libwayland-dev \
    python3-gi gir1.2-glib-2.0 python3-numpy python3-pil at-spi2-core gir1.2-atspi-2.0 python3-pyatspi \
    qml6-module-org-kde-desktop kde-style-breeze breeze-icon-theme plasma-integration fonts-noto-core libkf6kcmutils-bin systemd
  apt-get -y --no-install-recommends build-dep sparky-stereo-throw kpipewire
  for f in /etc/apt/sources.list.d/*; do case "$f" in */edition.list|*/multimedia.list|*/debian.sources) ;; *) echo "removing a source a package added: $f"; rm -f "$f";; esac; done
  dpkg-query -W kwin-wayland libkscreen-bin libkpipewire6 libkpipewirerecord6 sparky-stereo-throw gmediarender ffmpeg pipewire wireplumber \
    libgupnp-1.6-0 libgssdp-1.6-0 libkf6kcmutils-bin
  apt-get clean; rm -rf /var/lib/apt/lists/*' > "$LOG" 2>&1 || RC=$?
[ $RC -eq 0 ] && docker commit "$NAME" "$RIG_IMAGE" > /dev/null
docker rm "$NAME" > /dev/null
echo "rig-image exit $RC" >> "$LOG"
exit $RC
