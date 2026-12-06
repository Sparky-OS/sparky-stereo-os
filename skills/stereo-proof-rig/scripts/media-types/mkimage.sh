#!/bin/bash
# SPDX-License-Identifier: MIT
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not ([crash trap](../../SKILL.md#traps-that-fooled-us)).
# mkimage.sh TAG REPO_DIR APT_CONF_DIR LISTS_DIR: a rig image that holds what a fresh image of the edition holds, installed
# in the order of the ISO build's rootfs.sh (sparky-os/iso-build): SparkyLinux KDE's base names, the desktop, system,
# hardware-support and look metas with their Recommends, the languages and every language task, then the top meta without
# the optional role tasks. Left out, and said: the kernels' DKMS and initramfs runs (stubbed: no module is built), ZFS, the
# NVIDIA driver from NVIDIA's CUDA repository (a CDI row gets the host's driver), the installer.
# REPO_DIR: a signed tree of the edition (dists/mashtabba, pool, sparky-stereo-repo.asc), mounted read-only at /repo.
# APT_CONF_DIR: sparky-stereo-apt's pin files (sparky-stereo, sparky-stereo-only-ours) and its deb-multimedia source.
# LISTS_DIR: base-list.sh and sparky-kde-2026.09.names (iso-build) with base-remove.list and base-gone.tsv (lists).
# Environment: DOCKER_HOST, BASE_IMAGE (debian@sha256:... amd64), HTTPS_ONLY_APT (the house helper), NAME_PREFIX,
# APT_CACHE (a folder for apt's archives, outside the image), LOGS (default ./image-build-TAG), RIG_TOOLS (packages the
# rig needs beyond the image, installed last and listed apart).
set -euo pipefail
TAG=${1:?tag}; REPO=$(cd "${2:?repo tree}" && pwd); CONF=$(cd "${3:?apt configuration}" && pwd); LISTS=$(cd "${4:?lists folder}" && pwd)
: "${BASE_IMAGE:?debian@sha256:... pinned by digest}" "${HTTPS_ONLY_APT:?the https-only apt helper}" "${APT_CACHE:?a folder for apt archives}"
NAME=${NAME_PREFIX:-media-rig}-mk-$$
SAFE_TAG=${TAG//:/-}; SAFE_TAG=${SAFE_TAG//\//-}
LOGS=${LOGS:-$PWD/image-build-$SAFE_TAG}; mkdir -p "$LOGS" "$APT_CACHE"
RIG_TOOLS=${RIG_TOOLS:-qdbus-qt6 dbus-bin python3-gi gir1.2-glib-2.0 python3-numpy python3-pil wayland-utils libkf6config-bin libkscreen-bin pipewire-bin wireplumber pulseaudio-utils mesa-utils vainfo xdotool}
docker run --name "$NAME" --pull=never --ulimit core=1 --platform linux/amd64 --cpus 4 \
	--add-host repo.sparkyos.org:127.0.0.1 --add-host d2server:127.0.0.1 \
	--mount type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=$REPO,dst=/repo,readonly" --mount "type=bind,src=$CONF,dst=/aptconf,readonly" \
	--mount "type=bind,src=$LISTS,dst=/lists,readonly" --mount "type=bind,src=$APT_CACHE,dst=/var/cache/apt/archives" \
	--mount "type=bind,src=$LOGS,dst=/logs" -e "RIG_TOOLS=$RIG_TOOLS" -e "START_AT=${START_AT:-bootstrap}" \
	-e "STUB_POSTINST=${STUB_POSTINST-firmware-b43-installer firmware-b43legacy-installer}" "$BASE_IMAGE" bash -c '
set -euo pipefail; ulimit -c 0
export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8
A="apt-get -y -o Dpkg::Use-Pty=0 -o Acquire::Retries=5 -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"
step() { echo "== $(date -u +%T) $*" | tee -a /logs/steps.txt; }
# sparky-stereo-apt writes the published repository as a source; this rig reads the frozen tree only
drop_live() { rm -f /etc/apt/sources.list.d/sparky-stereo.sources; }
# a configure step a container cannot do (no network, no disks) is stubbed and said, then dpkg configures the rest
configure_rest() {
	for p in $STUB_POSTINST; do
		if [ -f /var/lib/dpkg/info/$p.postinst ] && ! dpkg-query -W -f "\${Status}" "$p" 2>/dev/null | grep -q " installed$"; then
			printf "#!/bin/sh\nexit 0\n" > /var/lib/dpkg/info/$p.postinst; step "stubbed: $p postinst (needs a download a container does not make)"
		fi
	done
	dpkg --configure -a >> /logs/configure-rest.txt 2>&1
}
inst() { # inst LOG ARGS...: apt-get install, and once more after configure_rest when the first run stops
	local log=$1; shift
	$A install "$@" > "$log" 2>&1 && return 0
	configure_rest; $A -f install >> "$log" 2>&1; $A install "$@" >> "$log" 2>&1 || { tail -40 "$log"; exit 1; }
}
sh /run/https-only-apt.sh
if [ "$START_AT" = bootstrap ]; then
step bootstrap
apt-get update > /logs/update0.txt 2>&1
$A --no-install-recommends install ca-certificates gpg curl > /logs/boot.txt 2>&1
curl -fsSL https://repo.sparkylinux.org/sparky-repo.asc -o /tmp/sparky.asc
got=$(gpg --show-keys --with-colons /tmp/sparky.asc | awk -F: "\$1==\"fpr\"{print \$10; exit}")
[ "$got" = 2517567C137975AC92300A385CA76B26C40956B8 ] || { echo "SparkyLinux key fingerprint $got" >&2; exit 1; }
install -m644 /tmp/sparky.asc /etc/apt/trusted.gpg.d/sparky-repo.asc
install -m644 /repo/sparky-stereo-repo.asc /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc
rm -f /etc/apt/sources.list.d/debian.sources
printf "Types: deb\nURIs: https://deb.debian.org/debian\nSuites: testing\nComponents: main contrib non-free non-free-firmware\nSigned-By: /usr/share/keyrings/debian-archive-keyring.gpg\n" > /etc/apt/sources.list.d/rig-debian.sources
printf "Types: deb\nURIs: https://repo.sparkylinux.org/\nSuites: core tiamat\nComponents: main\nSigned-By: /etc/apt/trusted.gpg.d/sparky-repo.asc\n" > /etc/apt/sources.list.d/rig-sparky.sources
printf "Types: deb\nURIs: file:/repo\nSuites: mashtabba\nComponents: main\nSigned-By: /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc\n" > /etc/apt/sources.list.d/rig-edition.sources
printf "Package: *\nPin: release o=SparkyLinux\nPin-Priority: 1001\n" > /etc/apt/preferences.d/sparky
cp /aptconf/sparky-stereo /aptconf/sparky-stereo-only-ours /etc/apt/preferences.d/
printf "Package: /^linux-(image|headers|binary|modules|signed|base)-.*amd64(-unsigned)?\$/\nPin: release o=Debian\nPin-Priority: -1\n" > /etc/apt/preferences.d/rig-no-debian-kernel
printf "#!/bin/sh\nexit 101\n" > /usr/sbin/policy-rc.d; chmod 755 /usr/sbin/policy-rc.d
# no initramfs and no DKMS module builds in the rig: the kernels are not booted here
mkdir -p /etc/initramfs-tools /etc/kernel/postinst.d /etc/kernel/header_postinst.d
printf "update_initramfs=no\n" > /etc/initramfs-tools/update-initramfs.conf
for f in /etc/kernel/postinst.d/dkms /etc/kernel/header_postinst.d/dkms /usr/sbin/dkms; do
	dpkg-divert --local --rename --add "$f" > /dev/null; printf "#!/bin/sh\nexit 0\n" > "$f"; chmod 755 "$f"
done
apt-get update > /logs/update1.txt 2>&1
$A --no-install-recommends install deb-multimedia-keyring > /logs/dmo-keyring.txt 2>&1
cp /aptconf/sparky-stereo-deb-multimedia.sources /etc/apt/sources.list.d/
sh /run/https-only-apt.sh
apt-get update > /logs/update2.txt 2>&1
$A dist-upgrade > /logs/dist-upgrade0.txt 2>&1
fi
# as rootfs.sh does: packages such as sparky-grub-theme run grub-mkconfig when configured; stubs while the tree is built
mkdir -p /boot/grub
for f in /usr/bin/os-prober /usr/sbin/grub-mkconfig; do
	dpkg-divert --list "$f" | grep -q . || dpkg-divert --local --rename --add "$f" > /dev/null
	printf "#!/bin/sh\nexit 0\n" > "$f"; chmod 755 "$f"
done
[ "$START_AT" = bootstrap ] || { apt-get update > /logs/update-resume.txt 2>&1; configure_rest; }
step "SparkyLinux KDE base names"
NAMES=/lists/sparky-kde-2026.09.names REMOVE=/lists/base-remove.list GONE=/lists/base-gone.tsv sh /lists/base-list.sh > /logs/base-names.txt
printf "%s\n" "keyboard-configuration keyboard-configuration/layoutcode string us" "firmware-ipw2x00 firmware-ipw2x00/license/accepted boolean true" "firmware-ivtv firmware-ivtv/license/accepted boolean true" | debconf-set-selections
inst /logs/install-base$([ "$START_AT" = bootstrap ] || echo -resume).txt $(cat /logs/base-names.txt)
drop_live
step "metas with their Recommends"
inst /logs/install-metas.txt sparky-stereo-desktop sparky-stereo-system sparky-stereo-hardware-support sparky-stereo-look
drop_live
step languages
inst /logs/install-languages.txt sparky-stereo-languages
tasks=$(/usr/lib/sparky-stereo-language-tasks/languages list)
inst /logs/install-language-tasks.txt --no-install-recommends $tasks
drop_live
step "top meta without the role tasks"
inst /logs/install-top.txt --no-install-recommends sparky-stereo
drop_live
step "the decoders rootfs.sh adds with the NVIDIA driver (Debian builds)"
$A --no-install-recommends install nvidia-vaapi-driver > /logs/install-nvidia-va.txt 2>&1 || echo "nvidia-vaapi-driver: not installable here, see install-nvidia-va.txt" | tee -a /logs/steps.txt
drop_live
useradd -m -u 1000 -s /bin/bash person
dpkg-query -W -f "\${Package}\t\${Architecture}\t\${Version}\n" > /logs/packages-image.tsv
step "rig tools (not on the image)"
$A --no-install-recommends install $RIG_TOOLS > /logs/install-rig-tools.txt 2>&1 || { tail -40 /logs/install-rig-tools.txt; exit 1; }
drop_live
dpkg-query -W -f "\${Package}\t\${Architecture}\t\${Version}\n" > /logs/packages-rig.tsv
step done
rm -rf /var/lib/apt/lists/*
chown -R 1000:1000 /logs /var/cache/apt/archives'
docker commit -c 'ENTRYPOINT []' -c 'CMD ["/bin/bash"]' "$NAME" "$TAG" > /dev/null
docker inspect -f '{{.Id}}' "$NAME" >> "${CONTAINER_IDS:-/dev/null}"
docker rm "$NAME" > /dev/null
