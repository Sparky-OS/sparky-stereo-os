#!/bin/bash
# rows-later.sh OUT IMAGE...: continuation 3, step 1, desktops Plasma creates after the first login (later.sh). For each
# image: (a) and (b) a new account logged in on one output, a second output added while the session runs, then a new
# activity made and switched to; (c) an account set on Plasma's Image with a picture of its own (moved to Stereo Image at
# its login where the look moves it), then a second output; (d) an account whose desktop the person set to Slideshow,
# then a second output. The accounts of (c) and (d) are the homes continuation 2 set up on the published image as a
# person sets them (PREP: evidence/step4/rows, prep-image-own and prep-slideshow). Both outputs in their 3D twin, so
# each capture has both eyes. Stereo Variety is quiet (no change at start or by time), so what shows is Plasma's.
# One fresh container per row, on the AMD card's render node, bounded at 60 s; OUT/rows.tsv: exit code, UTC start, end.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd); shift
NODE=${NODE:-/dev/dri/renderD128}
PREP=${PREP:-$HERE/../evidence/step4/rows}
QUIET='kv["change_on_start"] = "False"; kv["change_enabled"] = "False"; kv["internet_enabled"] = "False"'
row() { local name=$1 img=$2 mounts=$3; shift 3
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local t0; t0=$(date -u +%FT%TZ)
	RUN_MOUNTS=$mounts RENDER_NODE=$NODE LIMIT=60 bash "$HERE/run-case.sh" "$img" "$OUT/$name" later.sh USER_SETUP=/lane/seed-account.sh \
		"SEED_EDITS=$QUIET" OUTPUTS=2 STEREO_OUTPUT=1 "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" >> "$OUT/rows.tsv"
	echo "$name $img exit $rc"
}
for img in "$@"; do
	tag=${img##*:}
	row "$tag-new" "$img" "" NEW_ACTIVITY=1
	row "$tag-image-own" "$img" "$PREP/prep-image-own/seed:/seed:ro" SEED_HOME=/seed
	row "$tag-slideshow" "$img" "$PREP/prep-slideshow/seed:/seed:ro" SEED_HOME=/seed
done
echo done > "$OUT/done"
