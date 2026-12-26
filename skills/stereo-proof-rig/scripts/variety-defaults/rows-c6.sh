#!/bin/bash
# rows-c6.sh OUT RED_IMAGE GREEN_IMAGE: the rows of a moved desktop, each on a 3D output (both eyes) and a 2D one:
#   moved-pair   an account moved from Plasma's Image with its flat 3440x1440 picture (prep-image), then Variety sets a
#                marked pair on that desktop (flat.sh MODE=moved-pair): the pair is a pair;
#   earlier      an account with an earlier download of Variety's Bing source made by the published Variety (prep-variety,
#                the record in a sidecar), logged in on the image: Variety's once-only word, then Variety sets that
#                download (flat.sh MODE=earlier): whole;
#   tick         the moved account opens the wallpaper's settings, reads "Enable 3D" and ticks it (settingspage.sh
#                STEP=tick): the move's hold ends, the layer's pair shows;
#   untick-pair  a new account unticks "Enable 3D" on the page and applies, then Variety sets a marked pair
#                (settingspage.sh STEP=enable3d THEN_PAIR): the person's own untick keeps it as the file is.
# The prep homes are made on the published image (PREP_IMAGE, default vr677-rig:published2); OUT/prep-image may be copied
# from an earlier run. One fresh container per row on the AMD card's render node, bounded at 60 s; OUT/rows.tsv: exit code,
# UTC start and end. The pictures: flat-pictures/ beside this script (make-flat-pictures.py).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd)
NODE=${NODE:-/dev/dri/renderD128}; PICS=$HERE/flat-pictures
FLAT=flat-ultrawide-3440x1440.jpg; PAIR=stereo-pair-3840x1080.pns
QUIET='kv["change_on_start"] = "False"; kv["change_enabled"] = "False"; kv["internet_enabled"] = "False"'
row() { local name=$1 scenario=$2 img=$3 mounts=$4; shift 4
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local t0; t0=$(date -u +%FT%TZ)
	RUN_MOUNTS="$PICS:/pics:ro $mounts" RENDER_NODE=$NODE LIMIT=60 bash "$HERE/run-case.sh" "$img" "$OUT/$name" "$scenario" \
		USER_SETUP=/lane/seed-account.sh "SEED_EDITS=$QUIET" PIC=$FLAT "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" >> "$OUT/rows.tsv"
	echo "$name $img exit $rc"
}
row prep-image flat.sh "${PREP_IMAGE:-vr677-rig:published2}" "" MODE=prep-image
row prep-variety flat.sh "${PREP_IMAGE:-vr677-rig:published2}" "" MODE=prep-variety
for img in "$2" "$3"; do
	tag=${img##*:}
	for out in 3d 2d; do
		so=(); [ $out = 3d ] && so=(STEREO_OUTPUT=1)
		row "$tag-moved-pair-$out" flat.sh "$img" "$OUT/prep-image/seed:/seed:ro" MODE=moved-pair SEED_HOME=/seed PAIR=$PAIR "${so[@]}"
		row "$tag-earlier-$out" flat.sh "$img" "$OUT/prep-variety/seed:/seed:ro" MODE=earlier SEED_HOME=/seed "${so[@]}"
		row "$tag-tick-$out" settingspage.sh "$img" "$OUT/prep-image/seed:/seed:ro" SEED_HOME=/seed SKIP_PICK=1 STEP=tick "${so[@]}"
		row "$tag-untick-pair-$out" settingspage.sh "$img" "" STEP=enable3d THEN_PAIR=$PAIR "${so[@]}"
	done
done
echo done > "$OUT/done"
