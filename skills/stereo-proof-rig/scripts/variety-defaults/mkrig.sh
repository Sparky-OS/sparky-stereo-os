#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# mkrig.sh TAG REPO_DIR APT_CONF_DIR: the rig image for Stereo Variety's defaults (queue rows 677, 676, 980).
# Adapted from stereo-proof-rig/scripts/welcome-login/mkrig.sh: Debian testing pinned by digest, the edition's signed tree
# mounted at /repo, deb-multimedia and SparkyLinux's own repository (sparky-artwork), the edition's pins from the
# published sparky-stereo-apt; a Plasma session, the published Stereo Variety with its tray library, and every package
# the image takes that puts pictures in /usr/share/wallpapers, /usr/share/backgrounds, /usr/share/desktop-base or
# /usr/share/images/desktop-base. apt's lines go to LOGS.
# APT_CONF_DIR: sparky-stereo, sparky-stereo-only-ours, sparky-stereo-deb-multimedia.sources, sparkylinux.gpg.
# Environment: DOCKER_HOST, BASE_IMAGE (debian:testing@sha256:...), HTTPS_ONLY_APT, LOGS, CONTAINER_IDS, PREFIX.
set -euo pipefail
TAG=${1:?tag}; REPO=$(cd "${2:?repo tree}" && pwd); CONF=$(cd "${3:?apt configuration}" && pwd)
: "${BASE_IMAGE:?debian:testing@sha256:... (pin it by digest)}" "${HTTPS_ONLY_APT:?the build tree helper tools/https-only-apt.sh}"
: "${CONTAINER_IDS:?the lane folder .container-ids file}" "${PREFIX:?the lane prefix}"
NAME=${PREFIX}mkrig-$$
LOGS=${LOGS:?}; mkdir -p "$LOGS"
cleanup() { docker rm -f "$NAME" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$NAME" --ulimit core=1 --pull=never --platform linux/amd64 --cpus 4 \
	--mount type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=$REPO,dst=/repo,readonly" --mount "type=bind,src=$CONF,dst=/aptconf,readonly" \
	--mount "type=bind,src=$LOGS,dst=/logs" "$BASE_IMAGE" sh -c '
set -e; export DEBIAN_FRONTEND=noninteractive
sed -i "s/^Components: main$/Components: main contrib non-free non-free-firmware/" /etc/apt/sources.list.d/debian.sources
sh /run/https-only-apt.sh
apt-get -y update > /logs/update0.txt 2>&1
apt-get -y --no-install-recommends install ca-certificates gpg xz-utils > /logs/boot.txt 2>&1
install -m 644 /repo/sparky-stereo-repo.asc /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc
install -m 644 /aptconf/sparkylinux.gpg /etc/apt/trusted.gpg.d/sparkylinux.gpg
printf "Types: deb\nURIs: file:/repo\nSuites: mashtabba\nComponents: main\nSigned-By: /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc\n" > /etc/apt/sources.list.d/sparky-stereo.sources
printf "Types: deb\nURIs: https://repo.sparkylinux.org/\nSuites: core tiamat\nComponents: main\nSigned-By: /etc/apt/trusted.gpg.d/sparkylinux.gpg\n" > /etc/apt/sources.list.d/sparky.sources
apt-get -y update > /logs/update1.txt 2>&1
apt-get -y --no-install-recommends install deb-multimedia-keyring > /logs/dmo-keyring.txt 2>&1
cp /aptconf/sparky-stereo /aptconf/sparky-stereo-only-ours /etc/apt/preferences.d/
cp /aptconf/sparky-stereo-deb-multimedia.sources /etc/apt/sources.list.d/
sh /run/https-only-apt.sh
apt-get -y update > /logs/update2.txt 2>&1
apt-get -y -o Acquire::Retries=5 dist-upgrade > /logs/dist-upgrade.txt 2>&1
PKGS="kwin-wayland kwin-common plasma-workspace plasma-desktop kactivitymanagerd kded6 sparky-stereo-look libkf6config-bin qdbus-qt6 dbus-bin dbus-daemon dbus-x11 python3-gi gir1.2-glib-2.0 python3-numpy python3-pil xwayland fonts-dejavu-core fonts-noto-core locales libgl1-mesa-dri libegl-mesa0 mesa-vulkan-drivers procps psmisc kdialog imagemagick exiftool variety gir1.2-ayatanaappindicator3-0.1 desktop-base oxygen-wallpapers plasma-workspace-wallpapers sparky-artwork sparky-artwork-extra sparky-artwork-nature sparkyos-artwork sparky-stereo-video-wallpapers plasma-wallpaper-stereo-image"
apt-get -s --no-install-recommends install $PKGS > /logs/plan.txt 2>&1 || { tail -40 /logs/plan.txt; exit 1; }
apt-get -y -o Acquire::Retries=5 --no-install-recommends install $PKGS > /logs/install.txt 2>&1 || { tail -40 /logs/install.txt; exit 1; }
for l in en_US pt_BR de_DE pl_PL fr_FR es_ES ja_JP ko_KR zh_CN zh_TW; do sed -i "s/^# *\($l.UTF-8\)/\1/" /etc/locale.gen; done; locale-gen > /logs/locale-gen.txt 2>&1
useradd -m -u 1000 -s /bin/bash person 2>/dev/null || true
dpkg-query -W -f "\${Package} \${Version}\n" > /logs/packages.txt
apt-get clean; rm -rf /var/lib/apt/lists/*
chown -R 1000:1000 /logs' > /dev/null
docker inspect -f '{{.Id}}' "$NAME" >> "$CONTAINER_IDS"
docker start -a "$NAME"
docker commit -c 'ENTRYPOINT []' -c 'CMD ["/bin/bash"]' "$NAME" "$TAG" > /dev/null
echo "built $TAG"
