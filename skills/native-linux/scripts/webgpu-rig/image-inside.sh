#!/bin/bash
# The WebGPU rig's image (row 820), the part that runs inside the throwaway container (as root, apt only).
# Debian testing over HTTPS (the helper ran first), deb-multimedia for the same suite, and the published round's tree
# mounted read only at /repo with its own key and the two pin files the published sparky-stereo-apt ships.
# Installs the published browser, Stereo KWin and Mesa's Vulkan drivers (radv and lavapipe) and the capture tools.
set -euo pipefail
trap 'chown -R 1000:1000 /rigout' EXIT
export DEBIAN_FRONTEND=noninteractive
install -m 0644 /repo/sparky-stereo-repo.asc /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc
apt-get -y update
apt-get -y --no-install-recommends install gpgv
dpkg -i "$(ls /repo/pool/main/d/deb-multimedia-keyring/deb-multimedia-keyring_*_all.deb | sort -V | tail -n 1)"
cat > /etc/apt/sources.list.d/edition-published.sources <<'EOF'
Types: deb
URIs: file:/repo
Suites: mashtabba
Components: main
Signed-By: /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc
EOF
install -m 0644 /aptx/etc/apt/sources.list.d/sparky-stereo-deb-multimedia.sources /etc/apt/sources.list.d/
install -m 0644 /aptx/etc/apt/preferences.d/sparky-stereo /aptx/etc/apt/preferences.d/sparky-stereo-only-ours /etc/apt/preferences.d/
sh /run/https-only-apt.sh
apt-get -y update
apt-cache policy sparky-stereo-browser kwin-wayland mesa-vulkan-drivers libvulkan1 > /rigout/policy.txt
apt-get -y --no-install-recommends install sparky-stereo-browser kwin-wayland mesa-vulkan-drivers libvulkan1 vulkan-tools \
    libegl1 libgl1-mesa-dri dbus dbus-bin python3 python3-gi gir1.2-glib-2.0 python3-numpy python3-pil fonts-dejavu-core \
    ca-certificates procps libkscreen-bin
# The whole image on the published set and today's Debian, so that an upgrade proof made from it shows only what the
# packages under test bring (a base image older than the index made the plan pull libc6, dpkg and others).
apt-get -y dist-upgrade > /rigout/dist-upgrade.txt 2>&1
# A package that installs the edition's own source would reach the network; the rig uses the read-only tree only.
rm -f /etc/apt/sources.list.d/sparky-stereo.sources
# The packaged kwin_wayland carries a file capability a container refuses; a copy without it starts.
install -m 0755 /usr/bin/kwin_wayland /usr/local/bin/kwin_wayland
id rig >/dev/null 2>&1 || useradd --uid 1000 --create-home --shell /bin/bash rig
dpkg-query -W -f '${Package}\t${Version}\n' > /rigout/dpkg-l.txt
ls /usr/share/vulkan/icd.d/ > /rigout/icd.txt
apt-get clean
