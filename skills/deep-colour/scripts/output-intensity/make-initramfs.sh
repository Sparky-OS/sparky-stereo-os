#!/bin/bash
# make-initramfs.sh: the row 687 guest's initramfs from row 688's prepared one (deep-colour, first-colour-profile.md) (the published kernel's modules, a static
# BusyBox and drm-grab), with this row's init, row script, clients, chart and EDIDs.
set -euo pipefail
G=${GUEST_DIR:?the guest folder}
R=${RIG_DIR:?the folder with bin/colour-chart, bin/redraw-2d and chart/}
work=$G/initramfs-work
[ -d "$work" ] && { echo "remove $work first"; exit 1; }
cp -a "$G/prep/initramfs" "$work"
cp "$(dirname "$0")/guest-init.sh" "$work/init"
rm -f "$work"/rows/*
cp "$(dirname "$0")/guest-row-inside.sh" "$work/rows/row.sh"
cp "${ICC_FILE:?KWin autotests/data/Framework 13.icc}" "$work/rows/framework13.icc"
cp "$R/bin/colour-chart" "$R/bin/redraw-2d" "$R/chart/chart-1920x1080.xb48" "$work/rows/"
cp "$G"/edid/*.bin "$work/edid/"
chmod 755 "$work/init"
(cd "$work" && find . | cpio -o -H newc --quiet | gzip -1) > "$G/initramfs.cpio.gz"
ls -la "$G/initramfs.cpio.gz"
