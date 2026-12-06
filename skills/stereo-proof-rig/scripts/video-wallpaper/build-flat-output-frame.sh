#!/bin/sh
# SPDX-License-Identifier: MIT
# build-flat-output-frame.sh OUTDIR (row 635, the first video wallpapers): builds flat-output-frame from flat-output-frame.c
# beside this script, inside a throwaway Debian container that has the packages below (apt-get install -y
# --no-install-recommends gcc libc6-dev pkgconf libwayland-dev libwayland-bin libpipewire-0.3-dev plasma-wayland-protocols).
# Build it on the same Debian as the rig image, so the libraries it links are the rig's.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out=${1:?outdir}
work=$(mktemp -d)
xml=/usr/share/plasma-wayland-protocols/zkde-screencast-unstable-v1.xml
wayland-scanner client-header "$xml" "$work/zkde-screencast-unstable-v1-client-protocol.h"
wayland-scanner private-code "$xml" "$work/zkde-screencast-unstable-v1-protocol.c"
# shellcheck disable=SC2046
gcc -O2 -Wall -Wextra -I"$work" -o "$out/flat-output-frame" "$here/flat-output-frame.c" "$work/zkde-screencast-unstable-v1-protocol.c" \
	$(pkg-config --cflags --libs wayland-client libpipewire-0.3)
echo "$out/flat-output-frame"
