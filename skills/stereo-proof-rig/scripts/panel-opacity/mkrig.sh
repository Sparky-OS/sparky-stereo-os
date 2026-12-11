#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# SPDX-License-Identifier: MIT
# mkrig.sh TAG REPO_DIR APT_CONF_DIR [EXTRA_DEB_DIR]: the login rig image of queue row 685, adapted from the skill's
# stereo-proof-rig/scripts/login-splash/mkrig.sh: Debian testing pinned by digest (BASE_IMAGE), the edition's signed tree
# mounted at /repo as the only edition source, the published sparky-stereo-apt pins and deb-multimedia source, the
# session's packages, the looks under test, PyQt6 with QtSvg (the probe's windows, svg_render.py), and the .deb files of
# EXTRA_DEB_DIR installed over it with apt (their plan kept). Each container's full ID goes to CONTAINER_IDS before it is
# removed. The edition's repository name, and every name in NULL_HOSTS (a machine of the local network the rig must not
# reach), point at nothing. Environment: DOCKER_HOST, BASE_IMAGE, HTTPS_ONLY_APT, CONTAINER_IDS, NAME_PREFIX, LOGS,
# EXTRA_PACKAGES, NULL_HOSTS.
set -euo pipefail
TAG=${1:?tag}; REPO=$(cd "${2:?repo tree}" && pwd); CONF=$(cd "${3:?apt configuration}" && pwd); EXTRA=${4:-}
: "${BASE_IMAGE:?pin it by digest}" "${HTTPS_ONLY_APT:?the build tree helper tools/https-only-apt.sh}" "${CONTAINER_IDS:?}"
NAME=${NAME_PREFIX:?}-mk-$$
LOGS=${LOGS:?}; mkdir -p "$LOGS"
extra=(); [ -n "$EXTRA" ] && extra=(--mount "type=bind,src=$(cd "$EXTRA" && pwd),dst=/extra,readonly")
cleanup() { docker rm -f "$NAME" > /dev/null 2>&1 || true; }
trap cleanup EXIT
hosts=(--add-host repo.sparkyos.org:127.0.0.1); for h in ${NULL_HOSTS:-}; do hosts+=(--add-host "$h:127.0.0.1"); done
docker create --name "$NAME" --pull=never --ulimit core=1 --platform linux/amd64 --cpus 4 "${hosts[@]}" \
	--mount type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=$REPO,dst=/repo,readonly" --mount "type=bind,src=$CONF,dst=/aptconf,readonly" "${extra[@]}" \
	--mount "type=bind,src=$LOGS,dst=/logs" -e "EXTRA_PACKAGES=${EXTRA_PACKAGES:-}" "$BASE_IMAGE" sh -c '
set -e; ulimit -c 0; export DEBIAN_FRONTEND=noninteractive
sh /run/https-only-apt.sh
apt-get -y update > /logs/update0.txt 2>&1
apt-get -y --no-install-recommends install ca-certificates gpg xz-utils > /logs/boot.txt 2>&1
install -m 644 /repo/sparky-stereo-repo.asc /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc
printf "Types: deb\nURIs: file:/repo\nSuites: mashtabba\nComponents: main\nSigned-By: /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc\n" > /etc/apt/sources.list.d/sparky-stereo.sources
apt-get -y update > /logs/update1.txt 2>&1
apt-get -y --no-install-recommends install deb-multimedia-keyring > /logs/dmo-keyring.txt 2>&1
cp /aptconf/sparky-stereo /aptconf/sparky-stereo-only-ours /etc/apt/preferences.d/
cp /aptconf/sparky-stereo-deb-multimedia.sources /etc/apt/sources.list.d/
sh /run/https-only-apt.sh
apt-get -y update > /logs/update2.txt 2>&1
apt-get -y -o Acquire::Retries=5 --allow-downgrades dist-upgrade > /logs/dist-upgrade.txt 2>&1
PKGS="kwin-wayland plasma-workspace plasma-desktop kactivitymanagerd kded6 sparky-stereo-look plasma-theme-oxygen libkf6config-bin libkscreen-bin qdbus-qt6 dbus-bin dbus-daemon dbus-x11 python3-gi gir1.2-glib-2.0 python3-numpy python3-pil python3-pyqt6 python3-pyqt6.qtsvg libnotify-bin wayland-utils xwayland libstereo-declare1 qml6-module-qtquick fonts-dejavu-core fonts-noto-core locales procps ${EXTRA_PACKAGES:-}"
apt-get -s --no-install-recommends install $PKGS > /logs/plan.txt 2>&1 || { tail -40 /logs/plan.txt; exit 1; }
apt-get -y -o Acquire::Retries=5 --no-install-recommends install $PKGS > /logs/install.txt 2>&1 || { tail -30 /logs/install.txt; exit 1; }
if ls /extra/*.deb > /dev/null 2>&1; then
	apt-get -s --no-install-recommends install /extra/*.deb > /logs/extra-simulate.txt 2>&1 || { tail -30 /logs/extra-simulate.txt; exit 1; }
	apt-get -y --no-install-recommends install /extra/*.deb > /logs/extra.txt 2>&1 || { tail -30 /logs/extra.txt; exit 1; }
fi
sed -i "s/^# *\(en_US.UTF-8\)/\1/" /etc/locale.gen; locale-gen > /logs/locale-gen.txt 2>&1
useradd -m -u 1000 -s /bin/bash person 2>/dev/null || true
dpkg-query -W -f "\${Package} \${Version}\n" > /logs/packages.txt
dpkg --audit > /logs/audit.txt 2>&1 || true
apt-get clean; rm -rf /var/lib/apt/lists/*
chown -R 1000:1000 /logs' > /dev/null
docker inspect -f '{{.Id}}' "$NAME" >> "$CONTAINER_IDS"
docker start -a "$NAME"
docker commit -c 'ENTRYPOINT []' -c 'CMD ["/bin/bash"]' "$NAME" "$TAG" > /dev/null
echo "built $TAG"
