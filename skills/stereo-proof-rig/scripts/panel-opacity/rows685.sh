#!/bin/bash
# SPDX-License-Identifier: MIT
# rows685.sh SET OUT: queue row 685's rows, one fresh login each (run685.sh), in order; SET is red (pt685-rig:red: the
# published round with the accepted base stage, sparky-stereo-look 20261210.679.6), green (pt685-rig:green: the same
# with the first hand-back's three packages, 20261210.685.1) or final (pt685-rig:final: continuation 1's set,
# plasma-workspace 4:6.7.4-2+stereo3d17 and every look at 20261210.685.2). The upgrade rows take their accounts from the
# red rows' homes (OUT/red-*/home), so red runs first. Prints one line per row (name, exit, UTC start and end). Env: as run685.sh, and PICS_DIR (the
# folder of the flat wide picture), EMPTY_JS (an empty file that masks the update script in the control row).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SET=$1; OUT=$2
: "${PICS_DIR:?}" "${EMPTY_JS:?}"
img=pt685-rig:$SET
U=/rig685/user-setup685.sh
OXY=org.sparkystereo.desktop
UPD=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/sparky-stereo-panel-translucent.js
P_OXY="default=/usr/share/wallpapers/SparkyOSOxygen flatwide=/pics/flat-wide-3440x1440.png"
P_KG="kubabbar=/usr/share/wallpapers/kubabbar-glass flatwide=/pics/flat-wide-3440x1440.png"
row() { # row NAME [MOUNTS] VAR=VALUE...
	local name=$1 mounts=$2; shift 2
	RUN_MOUNTS="$PICS_DIR:/pics:ro $mounts" bash "$HERE/run685.sh" "$img" "$OUT/$SET-$name" NOSHOT=1 USER_SETUP=$U "$@" > "$OUT/$SET-$name.log" 2>&1
	echo "$SET-$name exit $? $(sed -n 's/^start \(\S*\).*/\1/p;s/^end \(\S*\).*/\1/p' "$OUT/$SET-$name/row.txt" | tr '\n' ' ')"
}
seed() { echo "$OUT/red-$1/home:/seed:ro"; }
row oxy-new "" MODES=2d LOOK=$OXY
row kg-new "" MODES=2d LOOK=kubabbar-glass
row kgm-new "" MODES=2d LOOK=kubabbar-glass-menubar DOCKS=2
row kg9-new "" MODES=2d LOOK=kubabbar-glass-9
row kg9m-new "" MODES=2d LOOK=kubabbar-glass-9-menubar DOCKS=2
row oxy-chosen-opaque "$(seed oxy-new)" MODES=2d CONFIG_SEED=/seed CHOSEN=1
row oxy-3d "" MODES=3d LOOK=$OXY "PICS=$P_OXY"
row kgm-3d "" MODES=3d LOOK=kubabbar-glass-menubar DOCKS=2 "PICS=$P_KG"
if [ "$SET" = green ] || [ "$SET" = final ]; then
	# a panel the person adds after the first login, as Add Panel adds it, and an opacity set in the session
	row oxy-addpanel "" MODES=2d LOOK=$OXY ADDPANEL=org.kde.plasma.desktop.emptyPanel
	row oxy-set-opaque "" MODES=2d LOOK=$OXY SETOPACITY=opaque
fi
if [ "$SET" = final ]; then
	row sb-new "" MODES=2d LOOK=org.kde.sparkyblack.desktop
	row qp-new "" MODES=2d LOOK=org.sparkystereo.qplatinum
	row kg-addpanel "" MODES=2d LOOK=kubabbar-glass ADDPANEL=org.kde.plasma.desktop.emptyPanel
	row sb-set-opaque "" MODES=2d LOOK=org.kde.sparkyblack.desktop SETOPACITY=opaque
	# a look that names no panel default keeps Plasma's own (Breeze: Adaptive)
	row breeze-addpanel "" MODES=2d LOOK=org.kde.breeze.desktop ADDPANEL=org.kde.plasma.desktop.emptyPanel
fi
if [ "$SET" = green ] || [ "$SET" = final ]; then
	row oxy-upgrade "$(seed oxy-new)" MODES=2d CONFIG_SEED=/seed
	row kg-upgrade "$(seed kg-new)" MODES=2d CONFIG_SEED=/seed
	row kgm-upgrade "$(seed kgm-new)" MODES=2d CONFIG_SEED=/seed DOCKS=2
	row kg9-upgrade "$(seed kg9-new)" MODES=2d CONFIG_SEED=/seed
	row oxy-chosen-adaptive "$(seed oxy-new)" MODES=2d CONFIG_SEED=/seed CHOSEN=0
	row oxy-upgrade-control-no-update "$(seed oxy-new) $EMPTY_JS:$UPD:ro" MODES=2d CONFIG_SEED=/seed
	row oxy-upgrade-3d "$(seed oxy-new)" MODES=3d CONFIG_SEED=/seed "PICS=$P_OXY"
fi
