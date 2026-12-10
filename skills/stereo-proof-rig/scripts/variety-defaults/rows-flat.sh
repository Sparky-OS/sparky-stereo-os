#!/bin/bash
# rows-flat.sh OUT IMAGE...: continuation 5's rows (flat.sh): a flat 3440x1440 picture without a mark (a) an account's own
# on Plasma's Image, moved at its login, (b) picked in Stereo Image's settings, (c) handed by Variety from a flat
# source (the Bing source's own save, a local stand-in); the unmarked 3840x1080 pair picked in (b) as the control; each
# on a 3D output (both eyes in the capture) and a 2D one. The home of (a) is made once on the published image (PREP_IMAGE,
# default vr677-rig:published2) and kept in OUT/prep-image/seed. One fresh container per row on the AMD card's render
# node, bounded at 60 s; OUT/rows.tsv: exit code, UTC start and end. With ENABLE3D=1 also: the moved account with
# "Enable 3D" switched on after the login, and its second login (its home after the first). With DAMAGED=1 an account
# whose own picture is a damaged file, moved at its login on each image; with MARKED=1 a marked pair carrying
# Variety's "mono", picked in the settings; MAIN=0 runs only those. The pictures:
# flat-pictures/ beside this script, made by make-flat-pictures.py.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd); shift
NODE=${NODE:-/dev/dri/renderD128}; PICS=$HERE/flat-pictures
FLAT=flat-ultrawide-3440x1440.jpg; PAIR=unmarked-pair-3840x1080.jpg; DAMAGED_PIC=damaged-picture.jpg
QUIET='kv["change_on_start"] = "False"; kv["change_enabled"] = "False"; kv["internet_enabled"] = "False"'
row() { local name=$1 img=$2 mounts=$3; shift 3
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local t0; t0=$(date -u +%FT%TZ)
	RUN_MOUNTS="$PICS:/pics:ro $mounts" RENDER_NODE=$NODE LIMIT=60 bash "$HERE/run-case.sh" "$img" "$OUT/$name" flat.sh \
		USER_SETUP=/lane/seed-account.sh "SEED_EDITS=$QUIET" "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" >> "$OUT/rows.tsv"
	echo "$name $img exit $rc"
}
if [ "${DAMAGED:-0}" = 1 ]; then
	# an account whose own picture on Plasma's Image is a damaged file: the move goes ahead with 3D on (look 679.4),
	# where 679.3 kept it undone with a problem at every login
	row prep-damaged "${PREP_IMAGE:-vr677-rig:published2}" "" MODE=prep-image PIC=$DAMAGED_PIC
	for img in "$@"; do
		row "${img##*:}-damaged-3d" "$img" "$OUT/prep-damaged/seed:/seed:ro" MODE=login SEED_HOME=/seed PIC=$DAMAGED_PIC STEREO_OUTPUT=1
	done
fi
if [ "${MARKED:-0}" = 1 ]; then
	# a marked pair (sTER) with Variety's sidecar word "mono", picked in the settings: the file's mark comes first
	for img in "$@"; do
		row "${img##*:}-b-marked-mono-3d" "$img" "" MODE=pick PIC=marked-pair-3840x1080.pns STEREO_OUTPUT=1
		row "${img##*:}-b-marked-mono-2d" "$img" "" MODE=pick PIC=marked-pair-3840x1080.pns
	done
fi
[ "${MAIN:-1}" = 1 ] || { echo done > "$OUT/done"; exit 0; }
row prep-image "${PREP_IMAGE:-vr677-rig:published2}" "" MODE=prep-image PIC=$FLAT
for img in "$@"; do
	tag=${img##*:}
	for out in 3d 2d; do
		so=(); [ $out = 3d ] && so=(STEREO_OUTPUT=1)
		row "$tag-a-$out" "$img" "$OUT/prep-image/seed:/seed:ro" MODE=login SEED_HOME=/seed PIC=$FLAT "${so[@]}"
		row "$tag-b-$out" "$img" "" MODE=pick PIC=$FLAT "${so[@]}"
		row "$tag-b-pair-$out" "$img" "" MODE=pick PIC=$PAIR "${so[@]}"
		row "$tag-c-$out" "$img" "" MODE=variety PIC=$FLAT "${so[@]}"
	done
	if [ "${ENABLE3D:-0}" = 1 ]; then
		row "$tag-a-enable3d-3d" "$img" "$OUT/prep-image/seed:/seed:ro" MODE=enable3d SEED_HOME=/seed PIC=$FLAT STEREO_OUTPUT=1
		# a second login of the moved account (its home after the first): nothing changes
		[ -d "$OUT/$tag-a-3d/home" ] && row "$tag-a-again-3d" "$img" "$OUT/$tag-a-3d/home:/seed:ro" MODE=login SEED_HOME=/seed PIC=$FLAT STEREO_OUTPUT=1
	fi
done
echo done > "$OUT/done"
