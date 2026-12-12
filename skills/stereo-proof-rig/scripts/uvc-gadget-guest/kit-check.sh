#!/bin/bash
# The real-driver camera rig (row 682): the guest reads the whole stereo-proof-rig/scripts folder as /kit (its setup and rows
# from uvc-gadget-guest/, the Qt probes the probes row builds from virtual-camera/controls/probes/). Check it before a boot:
# a kit taken as uvc-gadget-guest alone boots, and every row that needs a probe only says GAP (the main session's review of
# continuation 8). Exits 2 with a sentence naming what is missing.
# usage: kit-check.sh [ROW...]   (each ROW also needs rows/ROW.sh)
here=$(cd "$(dirname "$0")" && pwd)
kit=$(cd "$here/.." && pwd)
need=(uvc-gadget-guest/gcmd.sh uvc-gadget-guest/guest-run.sh uvc-gadget-guest/rows/common.sh
	uvc-gadget-guest/guest/setup.sh uvc-gadget-guest/guest/lib.sh uvc-gadget-guest/guest/gadget.sh
	uvc-gadget-guest/guest/uvc-feeder.c uvc-gadget-guest/guest/v4l2-grab.c
	virtual-camera/controls/probes/CMakeLists.txt virtual-camera/controls/probes/kcm-probe.cpp
	virtual-camera/controls/probes/qt-probe.cpp virtual-camera/controls/probes/qt-current-mode-preload.cpp
	virtual-camera/controls/probes/qt-current-mode-preload.map)
for r in "$@"; do need+=("uvc-gadget-guest/rows/${r%%:*}.sh"); done
missing=()
for f in "${need[@]}"; do [ -e "$kit/$f" ] || missing+=("$f"); done
if [ ${#missing[@]} -gt 0 ]; then
	echo "The rig's kit is not whole: $kit has no ${missing[*]}. The guest reads the whole stereo-proof-rig/scripts folder as /kit: take that folder of the branch, not uvc-gadget-guest alone." >&2
	exit 2
fi
