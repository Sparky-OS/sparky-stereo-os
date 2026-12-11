#!/bin/bash
# The rig's dummy_hcd for one installed kernel: the kernel's own dummy_hcd.c of that release, checked by its SHA-256, with
# 0001-dummy_hcd-isochronous-transfers-for-the-uvc-gadget.patch, built against the kernel's headers package.
# usage: build-module.sh KERNEL_RELEASE OUT_DIR      (needs the network for the one source file and linux-headers-RELEASE)
# DUMMY_HCD_SHA256 overrides the sum, which is v7.3.7's; another kernel's file stops the build until its sum is given.
set -euo pipefail
rel=${1:?kernel release, e.g. 7.3.7-stereo3d19}
out=${2:?output folder}
here=$(cd "$(dirname "$0")" && pwd)
tag=v${rel%%-*}
sum=${DUMMY_HCD_SHA256:-7e568599c2199a908a3bb44e8e018140d93d3178b01086f8930f81ded708986d}
w=$(mktemp -d)
trap 'rm -rf -- "$w"' EXIT
src=$w/drivers/usb/gadget/udc
mkdir -p "$src"
curl -4 -fsS --max-time 120 -o "$src/dummy_hcd.c" \
	"https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/drivers/usb/gadget/udc/dummy_hcd.c?h=$tag"
echo "$sum  $src/dummy_hcd.c" | sha256sum -c --quiet || { echo "dummy_hcd.c of $tag is not the file this patch was made for" >&2; exit 1; }
patch -d "$w" -p1 --quiet <"$here/0001-dummy_hcd-isochronous-transfers-for-the-uvc-gadget.patch"
printf 'obj-m := dummy_hcd.o\n' >"$src/Kbuild"
make -s -C "/usr/src/linux-headers-$rel" M="$src" -j4 modules
mkdir -p "$out"
cp "$src/dummy_hcd.ko" "$out/"
modinfo "$out/dummy_hcd.ko" | grep -E '^(vermagic|srcversion):'
