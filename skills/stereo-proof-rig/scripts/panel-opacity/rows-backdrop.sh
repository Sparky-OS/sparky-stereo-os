#!/bin/bash
# SPDX-License-Identifier: MIT
# rows-backdrop.sh OUT BACKDROP_DIR: queue row 685 continuation 1, step 2: what KWin 6.7.4 does to the backdrop behind a
# translucent panel when the Plasma style asks for blur and contrast ([BlurBehindEffect], [ContrastEffect] in its
# plasmarc, mounted over the installed one) and KWin's blur effect is on (the account's kwinrc [Plugins]
# blurEnabled=true), against the same look without, on a 2D and a 3D output, with the look's own wallpaper and a flat wide
# picture over Stereo Image. A control asks for contrast alone. Env: as run685.sh, PICS_DIR, IMG (default
# pt685-rig:green; the rerun takes pt685-rig:final).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=$1; BD=$2; : "${PICS_DIR:?}"
img=${IMG:-pt685-rig:green}; U=/rig685/user-setup685.sh
OXY=org.sparkystereo.desktop; OXYRC=/usr/share/plasma/desktoptheme/sparky-stereo-oxygen/plasmarc; KGRC=/usr/share/plasma/desktoptheme/kubabbar-glass/plasmarc
P_OXY="default=/usr/share/wallpapers/SparkyOSOxygen flatwide=/pics/flat-wide-3440x1440.png"
P_KG="kubabbar=/usr/share/wallpapers/kubabbar-glass flatwide=/pics/flat-wide-3440x1440.png"
row() { local name=$1 mounts=$2; shift 2
	RUN_MOUNTS="$PICS_DIR:/pics:ro $mounts" bash "$HERE/run685.sh" "$img" "$OUT/$name" NOSHOT=1 USER_SETUP=$U "$@" > "$OUT/$name.log" 2>&1
	echo "$name exit $? $(sed -n 's/^start \(\S*\).*/\1/p;s/^end \(\S*\).*/\1/p' "$OUT/$name/row.txt" | tr '\n' ' ')"; }
row oxy-base-2d "" MODES=2d LOOK=$OXY "PICS=$P_OXY"
row oxy-blur-2d "$BD/oxy-blur-contrast.plasmarc:$OXYRC:ro" MODES=2d LOOK=$OXY "PICS=$P_OXY" "EXTRA_KWINRC=Plugins:blurEnabled=true"
row oxy-contrast-only-2d "$BD/oxy-contrast-only.plasmarc:$OXYRC:ro" MODES=2d LOOK=$OXY "PICS=$P_OXY" "EXTRA_KWINRC=Plugins:blurEnabled=true"
row oxy-blur-3d "$BD/oxy-blur-contrast.plasmarc:$OXYRC:ro" MODES=3d LOOK=$OXY "PICS=$P_OXY" "EXTRA_KWINRC=Plugins:blurEnabled=true"
row kgm-base-2d "" MODES=2d LOOK=kubabbar-glass-menubar DOCKS=2 "PICS=$P_KG"
row kgm-blur-2d "$BD/kg-blur-contrast.plasmarc:$KGRC:ro" MODES=2d LOOK=kubabbar-glass-menubar DOCKS=2 "PICS=$P_KG" "EXTRA_KWINRC=Plugins:blurEnabled=true"
row kgm-blur-3d "$BD/kg-blur-contrast.plasmarc:$KGRC:ro" MODES=3d LOOK=kubabbar-glass-menubar DOCKS=2 "PICS=$P_KG" "EXTRA_KWINRC=Plugins:blurEnabled=true"
