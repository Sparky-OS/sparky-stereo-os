#!/bin/bash
# rows-settings.sh OUT RED_IMAGE GREEN_IMAGE: continuation 5, Stereo Image's settings page (settingspage.sh): a new account
# picks the flat 3440x1440 picture, the page opens (kcmshell6 kcm_wallpaper) and is read through AT-SPI; on the green
# image also "Enable 3D" unticked and applied, and the picture's "3D Input Format" set to "Not 3D" and applied. 3D output.
# MENU=1 adds the menu's swap item (red and green); MAIN=0 runs only those.
# One fresh container per row on the AMD card's render node, bounded at 60 s; OUT/rows.tsv: exit code, UTC start and end.
# The picture: flat-pictures/ beside this script, made by make-flat-pictures.py.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd)
NODE=${NODE:-/dev/dri/renderD128}
QUIET='kv["change_on_start"] = "False"; kv["change_enabled"] = "False"; kv["internet_enabled"] = "False"'
row() { local name=$1 img=$2; shift 2
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local t0; t0=$(date -u +%FT%TZ)
	RUN_MOUNTS="$HERE/flat-pictures:/pics:ro" RENDER_NODE=$NODE LIMIT=60 bash "$HERE/run-case.sh" "$img" "$OUT/$name" settingspage.sh \
		USER_SETUP=/lane/seed-account.sh "SEED_EDITS=$QUIET" PIC=flat-ultrawide-3440x1440.jpg STEREO_OUTPUT=1 "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" >> "$OUT/rows.tsv"
	echo "$name $img exit $rc"
}
if [ "${MAIN:-1}" = 1 ]; then
	row red-page "$2"
	row green-page "$3"
	row green-enable3d "$3" STEP=enable3d
	row green-not3d "$3" STEP=notmono
fi
if [ "${MENU:-0}" = 1 ]; then
	# the swap item of the menu: an unmarked pair the desktop shows in 3D, the flat ultrawide (shown as a pair by its
	# shape while Enable 3D is on), and the same with Enable 3D unticked
	row red-menu-pair "$2" STEP=menu PIC=unmarked-pair-3840x1080.jpg
	row green-menu-pair "$3" STEP=menu PIC=unmarked-pair-3840x1080.jpg
	row green-menu-flat "$3" STEP=menu
	row green-menu-flat-off "$3" STEP=menu-off
fi
echo done > "$OUT/done"
