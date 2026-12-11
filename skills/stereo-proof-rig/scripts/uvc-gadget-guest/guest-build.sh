#!/bin/bash
# The real-driver camera rig (row 682): a QEMU guest root with the edition's kernel, the rig's dummy_hcd (isochronous
# transfers) built for it, and the published camera stack: PipeWire, WirePlumber, GStreamer, Qt Multimedia, Kamoso,
# sparky-stereo-camera, xdg-desktop-portal, Xvfb, FFmpeg, and the build tools for the feeder and the Qt probes.
# Debian testing with the edition's published tree pinned first (o=Sparky Stereo OS, 1001) and deb-multimedia beside it.
# Adapted from row 681's tests/network-folder-mount/guest-build.sh.
# usage: guest-build.sh OUT KERNEL_IMAGE_DEB EDITION_TREE     (writes OUT/{root.ext4,initrd.img,vmlinuz,BUILD-INFO})
# Environment: DOCKER_HOST (your socket), PREFIX (names of containers and images; default cm682b-), BASE (a Debian testing
# amd64 image already on the daemon, taken by digest under your prefix), IDS (the file that gets every container's full id).
set -euo pipefail
: "${DOCKER_HOST:?the socket}"
O=${1:?output folder}; deb=$(readlink -f "${2:?linux-image deb}"); tree=$(readlink -f "${3:?the published tree}")
P=${PREFIX:-cm682b-}; BASE=${BASE:?a Debian testing amd64 image by digest under your prefix}; IDS=${IDS:?file for container ids}
K=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$O"
uid=$(id -u); gid=$(id -g)
note_id() { docker inspect -f '{{.Id}}' "$1" >>"$IDS"; }
cleanup() { for c in "${P}gbroot" "${P}gbimg" "${P}gbtools"; do docker inspect "$c" >/dev/null 2>&1 && { note_id "$c"; docker rm -f "$c" >/dev/null; }; done; true; }
trap cleanup EXIT
rel=$(dpkg-deb -f "$deb" Package | sed 's/^linux-image-//')

if ! docker image inspect "${P}tools:forky" >/dev/null 2>&1; then
	docker run --name "${P}gbtools" --pull=never --ulimit core=1 --cpus 4 --platform linux/amd64 \
		-v /etc/ssl/certs/ca-certificates.crt:/run/host-ca.crt:ro -v /K3D/partners/https-only-apt.sh:/run/https-only-apt.sh:ro \
		"$BASE" sh -c 'set -e; sh /run/https-only-apt.sh >/dev/null
apt-get update -q >/dev/null
DEBIAN_FRONTEND=noninteractive apt-get -y -q install --no-install-recommends qemu-system-x86 e2fsprogs python3 >/dev/null
apt-get clean; rm -rf /var/lib/apt/lists/*'
	docker commit "${P}gbtools" "${P}tools:forky" >/dev/null
	note_id "${P}gbtools"; docker rm "${P}gbtools" >/dev/null
	echo "image ${P}tools:forky made"
fi

docker run --name "${P}gbroot" --pull=never --ulimit core=1 --cpus 4 --platform linux/amd64 \
	--add-host repo.sparkyos.org:127.0.0.1 \
	-v /etc/ssl/certs/ca-certificates.crt:/run/host-ca.crt:ro -v /K3D/partners/https-only-apt.sh:/run/https-only-apt.sh:ro \
	-v "$deb":/run/image.deb:ro -v "$tree":/repo:ro -v "$K":/run/kit:ro -e REL="$rel" \
	"$BASE" bash -c '
set -euo pipefail
sh /run/https-only-apt.sh >/dev/null
printf "Types: deb\nURIs: file:/repo\nSuites: mashtabba\nComponents: main\nSigned-By: /repo/sparky-stereo-repo.asc\n" >/etc/apt/sources.list.d/edition.sources
printf "Package: *\nPin: release o=Sparky Stereo OS\nPin-Priority: 1001\n" >/etc/apt/preferences.d/edition
apt-get update -q >/dev/null
DEBIAN_FRONTEND=noninteractive apt-get -y -q install --no-install-recommends deb-multimedia-keyring >/var/tmp/apt0.log 2>&1 || { tail -20 /var/tmp/apt0.log; exit 1; }
k=$(ls /usr/share/keyrings/deb-multimedia-keyring.* | head -n1)
printf "Types: deb\nURIs: https://www.deb-multimedia.org\nSuites: forky\nComponents: main non-free\nSigned-By: %s\n" "$k" >/etc/apt/sources.list.d/multimedia.sources
apt-get update -q >/dev/null
DEBIAN_FRONTEND=noninteractive apt-get -y -q install --no-install-recommends \
  systemd systemd-sysv udev dbus dbus-user-session kmod iproute2 procps util-linux psmisc python3 python3-gi gir1.2-gstreamer-1.0 \
  ca-certificates locales initramfs-tools zstd strace lsof gdb curl patch make gcc libc6-dev g++ cmake ninja-build usbutils \
  "linux-headers-$REL" \
  pipewire pipewire-bin wireplumber gstreamer1.0-pipewire gstreamer1.0-tools gstreamer1.0-plugins-base gstreamer1.0-plugins-good \
  gstreamer1.0-plugins-bad gstreamer1.0-gl gstreamer1.0-libav v4l-utils ffmpeg xvfb x11-utils x11-apps xdg-desktop-portal \
  libqt6multimedia6 qml6-module-qtmultimedia qt6-multimedia-dev qt6-base-dev qt6-declarative-dev libkf6coreaddons-dev libkf6kcmutils-dev \
  sparky-stereo-camera sparky-stereo-problems kamoso libgl1-mesa-dri libegl-mesa0 mesa-utils fonts-dejavu-core xdotool \
  >/var/tmp/apt.log 2>&1 || { tail -40 /var/tmp/apt.log; exit 1; }
rm -f /etc/apt/sources.list.d/sparky-stereo.sources
for l in en_US de_DE pt_BR; do localedef -i "$l" -f UTF-8 "$l.UTF-8"; done
mkdir -p /var/tmp/img /usr/lib/modules
dpkg-deb -x /run/image.deb /var/tmp/img
cp -a /var/tmp/img/lib/modules/. /usr/lib/modules/ 2>/dev/null || cp -a /var/tmp/img/usr/lib/modules/. /usr/lib/modules/
cp -a /var/tmp/img/boot/. /boot/
rm -rf /var/tmp/img
mkdir -p "/usr/lib/modules/$REL/updates"
bash /run/kit/dummy-hcd-iso/build-module.sh "$REL" "/usr/lib/modules/$REL/updates"
depmod -a "$REL"
echo "$REL" >/boot/RIG-REL
sed -i "s/^MODULES=.*/MODULES=most/" /etc/initramfs-tools/initramfs.conf
printf "virtio_pci\nvirtio_blk\next4\n" >>/etc/initramfs-tools/modules
update-initramfs -c -k "$REL" >/var/tmp/initramfs.log 2>&1 || { tail -20 /var/tmp/initramfs.log; exit 1; }
dpkg-query -W -f="\${Package} \${Version}\n" pipewire pipewire-bin libspa-0.2-modules libpipewire-0.3-0t64 wireplumber gstreamer1.0-pipewire \
  libqt6multimedia6 qml6-module-qtmultimedia sparky-stereo-camera kamoso xdg-desktop-portal ffmpeg libavcodec63 \
  gstreamer1.0-plugins-good gstreamer1.0-plugins-bad "linux-headers-$REL" >/boot/RIG-PACKAGES
echo "dummy_hcd $(modinfo -F srcversion "/usr/lib/modules/$REL/updates/dummy_hcd.ko") $(sha256sum "/usr/lib/modules/$REL/updates/dummy_hcd.ko" | cut -c1-64)" >>/boot/RIG-PACKAGES
rm -f /etc/apt/sources.list.d/edition.sources /etc/apt/sources.list.d/multimedia.sources
apt-get clean; rm -rf /var/lib/apt/lists/*
useradd -m -u 1000 -s /bin/bash -G video,audio,render -c Person person
mkdir -p /kit /results /sets
install -m 755 /run/kit/guest/setup.sh /usr/local/sbin/rig-setup.image
install -m 755 /run/kit/guest/rig-setup /usr/local/sbin/rig-setup
install -m 644 /run/kit/guest/rig-setup.service /etc/systemd/system/rig-setup.service
ln -sf /etc/systemd/system/rig-setup.service /etc/systemd/system/multi-user.target.wants/rig-setup.service
ln -sf /lib/systemd/system/multi-user.target /etc/systemd/system/default.target
for u in apt-daily.timer apt-daily-upgrade.timer e2scrub_all.timer fstrim.timer man-db.timer dpkg-db-backup.timer; do ln -sf /dev/null /etc/systemd/system/$u; done
: >/etc/machine-id
echo RIG-ROOT-OK' 2>&1 | tail -8
docker logs "${P}gbroot" 2>&1 | grep -q RIG-ROOT-OK || { echo "guest root build failed"; exit 1; }
docker export "${P}gbroot" >"$O/root.tar"
docker cp "${P}gbroot:/boot/RIG-PACKAGES" "$O/PACKAGES"
note_id "${P}gbroot"; docker rm "${P}gbroot" >/dev/null

docker run --name "${P}gbimg" --pull=never --ulimit core=1 --network none -v "$O":/g "${P}tools:forky" bash -c "
set -e
mkdir /r && tar -xf /g/root.tar -C /r
rm -f /g/root.ext4
mke2fs -q -t ext4 -L rigroot -d /r /g/root.ext4 16G
rel=\$(cat /r/boot/RIG-REL)
cp /r/boot/vmlinuz-\$rel /g/vmlinuz
cp /r/boot/initrd.img-\$rel /g/initrd.img
chown $uid:$gid /g/root.ext4 /g/vmlinuz /g/initrd.img
echo RIG-IMG-OK" | tail -3
docker logs "${P}gbimg" 2>&1 | grep -q RIG-IMG-OK || { echo "guest image failed"; exit 1; }
note_id "${P}gbimg"; docker rm "${P}gbimg" >/dev/null
rm -f "$O/root.tar"
{
	echo "built $(date -u +%FT%TZ) from $(basename "$deb") ($(sha256sum "$deb" | cut -c1-64)), the published tree $tree, base $BASE"
	sha256sum "$O/root.ext4" "$O/initrd.img" "$O/vmlinuz" | sed "s#$O/##"
	cat "$O/PACKAGES"
} >"$O/BUILD-INFO"
cat "$O/BUILD-INFO"
