#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# SPDX-License-Identifier: MIT
# mkrig.sh KIND TAG LOGS: the rig image (row 819), adapted from stereo-proof-rig/scripts/panel-opacity/mkrig.sh.
# KIND edition: Debian testing (BASE_IMAGE, by digest) with the edition's published tree at /repo (file: source, the
#   published pins of sparky-stereo-apt and its deb-multimedia source from APTCONF), the session's packages, the build
#   dependencies of upstream Bino, and the edition's own bino (the control).
# KIND debian: the same packages from Debian testing alone, nothing of the edition (the control "without ours").
# Each container's full ID goes to CONTAINER_IDS before it is removed. The edition's repository name and every name in NULL_HOSTS point at nothing. Environment: DOCKER_HOST, BASE_IMAGE, PREFIX, REPO_TREE (the published tree's real path: the daemon does not follow a symbolic link), APTCONF (sparky-stereo, sparky-stereo-only-ours and sparky-stereo-deb-multimedia.sources from the published sparky-stereo-apt), HTTPS_ONLY_APT, CONTAINER_IDS, NULL_HOSTS.
set -euo pipefail
KIND=${1:?edition|debian}; TAG=${2:?tag}; LOGS=${3:?log folder}
: "${BASE_IMAGE:?pin it by digest}" "${CONTAINER_IDS:?}" "${APTCONF:?}"
: "${HTTPS_ONLY_APT:?the https-only apt helper of the build tree}" "${REPO_TREE:?the published tree, its real path}"
mkdir -p "$LOGS"; LOGS=$(cd "$LOGS" && pwd)
NAME=${PREFIX:?a short prefix for containers and images}-mk-$KIND-$$
hosts=(--add-host repo.sparkyos.org:127.0.0.1); for h in ${NULL_HOSTS:-}; do hosts+=(--add-host "$h:127.0.0.1"); done
cleanup() { docker rm -f "$NAME" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$NAME" --pull=never --ulimit core=1 --platform linux/amd64 --cpus 4 \
	"${hosts[@]}" \
	--mount type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount type=bind,src=$REPO_TREE,dst=/repo,readonly \
	--mount "type=bind,src=$APTCONF,dst=/aptconf,readonly" \
	--mount "type=bind,src=$LOGS,dst=/logs" -e "KIND=$KIND" "$BASE_IMAGE" sh -c '
set -e; ulimit -c 0; export DEBIAN_FRONTEND=noninteractive
sh /run/https-only-apt.sh
apt-get -y update > /logs/update0.txt 2>&1
apt-get -y --no-install-recommends install ca-certificates gpg xz-utils > /logs/boot.txt 2>&1
if [ "$KIND" = edition ]; then
	install -m 644 /repo/sparky-stereo-repo.asc /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc
	printf "Types: deb\nURIs: file:/repo\nSuites: mashtabba\nComponents: main\nSigned-By: /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc\n" > /etc/apt/sources.list.d/sparky-stereo.sources
	apt-get -y update > /logs/update1.txt 2>&1
	apt-get -y --no-install-recommends install deb-multimedia-keyring > /logs/dmo-keyring.txt 2>&1
	cp /aptconf/sparky-stereo /aptconf/sparky-stereo-only-ours /etc/apt/preferences.d/
	cp /aptconf/sparky-stereo-deb-multimedia.sources /etc/apt/sources.list.d/
	sh /run/https-only-apt.sh
	apt-get -y update > /logs/update2.txt 2>&1
	apt-get -y -o Acquire::Retries=5 --allow-downgrades dist-upgrade > /logs/dist-upgrade.txt 2>&1
	OURS="bino"
else
	OURS=""
fi
PKGS="kwin-wayland xwayland qt6-wayland qt6-qpa-plugins qt6-svg-plugins libxcb-cursor0 libkf6config-bin libkscreen-bin dbus-daemon dbus-bin dbus-x11 python3-gi gir1.2-glib-2.0 python3-numpy python3-pil python3-xlib mesa-utils x11-utils xdotool ffmpeg libvulkan1 mesa-vulkan-drivers libegl-mesa0 libglx-mesa0 wayland-utils procps fonts-dejavu-core cmake g++ make pkg-config qt6-base-dev qt6-multimedia-dev qt6-tools-dev qt6-tools-dev-tools qt6-l10n-tools libgl-dev libegl-dev $OURS"
apt-get -s --no-install-recommends install $PKGS > /logs/plan.txt 2>&1 || { tail -40 /logs/plan.txt; exit 1; }
apt-get -y -o Acquire::Retries=5 --no-install-recommends install $PKGS > /logs/install.txt 2>&1 || { tail -30 /logs/install.txt; exit 1; }
useradd -m -u 1000 -s /bin/bash person 2>/dev/null || true
dpkg-query -W -f "\${Package} \${Version}\n" > /logs/packages.txt
apt-cache policy kwin-wayland libqt6gui6 libgl1-mesa-dri xwayland bino ffmpeg > /logs/policy.txt 2>&1 || true
dpkg --audit > /logs/audit.txt 2>&1 || true
apt-get clean; rm -rf /var/lib/apt/lists/*
chown -R 1000:1000 /logs' > /dev/null
docker inspect -f '{{.Id}}' "$NAME" >> "$CONTAINER_IDS"
docker start -a "$NAME"
docker commit -c 'ENTRYPOINT []' -c 'CMD ["/bin/bash"]' "$NAME" "$TAG" > /dev/null
echo "built $TAG"
