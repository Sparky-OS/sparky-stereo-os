#!/bin/bash
# rows-final.sh OUT IMAGE...: continuation 4, the final rows of desktops Plasma creates (later.sh) on each image:
# new (a new account, the second output added live, then a new activity), image-own on a 3D and on a 2D output (an
# account set on Plasma's Image with a picture of its own, moved at its login where the look moves it, then the second
# output), slideshow (an account the person set to Slideshow, then the second output); then internet (rows 677 and 679
# in one login: lane 679's check of a new account's web and torrent defaults beside this row's desktops). The homes of
# image-own and slideshow are continuation 2's prep rows (PREP). Stereo Variety quiet. One fresh container per row on the
# AMD card's render node, bounded at 60 s; OUT/rows.tsv: exit code, UTC start and end.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd); shift
NODE=${NODE:-/dev/dri/renderD128}
PREP=${PREP:-$HERE/../evidence/step4/rows}
LOOK=${LOOK:?the look recipe folder, for the check of lane 679}; PROBE=${PROBE:?the folder holding media-probe}
QUIET='kv["change_on_start"] = "False"; kv["change_enabled"] = "False"; kv["internet_enabled"] = "False"'
row() { local name=$1 img=$2 scen=$3 mounts=$4; shift 4
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local t0; t0=$(date -u +%FT%TZ)
	RUN_MOUNTS=$mounts RENDER_NODE=$NODE LIMIT=60 bash "$HERE/run-case.sh" "$img" "$OUT/$name" "$scen" USER_SETUP=/lane/seed-account.sh \
		"SEED_EDITS=$QUIET" "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" >> "$OUT/rows.tsv"
	echo "$name $img exit $rc"
}
for img in "$@"; do
	tag=${img##*:}
	row "$tag-new" "$img" later.sh "" OUTPUTS=2 STEREO_OUTPUT=1 NEW_ACTIVITY=1
	row "$tag-image-own" "$img" later.sh "$PREP/prep-image-own/seed:/seed:ro" SEED_HOME=/seed OUTPUTS=2 STEREO_OUTPUT=1
	row "$tag-image-own-2d" "$img" later.sh "$PREP/prep-image-own/seed:/seed:ro" SEED_HOME=/seed OUTPUTS=2
	row "$tag-slideshow" "$img" later.sh "$PREP/prep-slideshow/seed:/seed:ro" SEED_HOME=/seed OUTPUTS=2 STEREO_OUTPUT=1
	row "$tag-internet" "$img" internet.sh "$LOOK:/look:ro $PROBE:/probe:ro"
done
echo done > "$OUT/done"
