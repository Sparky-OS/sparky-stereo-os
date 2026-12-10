#!/bin/bash
# rows-step4.sh OUT: continuation 2, step 4, the accounts (acct.sh). An account's desktop is first set on the published
# image as a person sets it (prep: Plasma's Image with a picture of its own, "Scaled, keep proportions" (FillMode 1, Image.PreserveAspectFit) and a red background
# colour; Slideshow on a folder of its own; Stereo Image with the same picture and settings), then logged in on the
# image under test with that home: vr677-rig:final (sparky-stereo-look 20261210.677) green, vr677-rig:published2 red. A
# new account on each, 2D and 3D; the moved account logged in a second time (nothing happens twice). Stereo Variety is
# quiet in every row (no change at start or by time), so what shows is the account's own. One fresh container per row,
# 2D unless named 3d, on the AMD card's render node, bounded at 60 s; OUT/rows.tsv gets exit codes and UTC times.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd)
NODE=/dev/dri/renderD128
QUIET='kv["change_on_start"] = "False"; kv["change_enabled"] = "False"; kv["internet_enabled"] = "False"'
row() { local name=$1 img=$2 mounts=$3; shift 3
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local t0; t0=$(date -u +%FT%TZ)
	RUN_MOUNTS=$mounts RENDER_NODE=$NODE LIMIT=60 bash "$HERE/run-case.sh" "$img" "$OUT/$name" acct.sh USER_SETUP=/lane/seed-account.sh \
		"SEED_EDITS=$QUIET" "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" >> "$OUT/rows.tsv"
}
# NEW: the image under test (default vr677-rig:final); PREP_FROM: a folder whose prep-* homes are used instead of making
# them again; SIDES: "green red" (default) or one of them.
PUB=vr677-rig:published2; NEW=${NEW:-vr677-rig:final}; PREP=${PREP_FROM:-$OUT}
[ -n "${PREP_FROM:-}" ] || for a in image-own slideshow stereo; do row "prep-$a" "$PUB" "" ACCT_PHASE=prep "ACCT=$a"; done
for side in ${SIDES:-green red}; do case $side in green) side=green:$NEW ;; red) side=red:$PUB ;; esac
	s=${side%%:*}; img=${side#*:}
	row "$s-new" "$img" "" ACCT=new
	row "$s-new-3d" "$img" "" ACCT=new STEREO_OUTPUT=1
	for a in image-own slideshow stereo; do
		files=; [ "$a" = slideshow ] && files="FILES=/usr/share/wallpapers/SparkyStereoAvogadroCaffeine/contents/images/1920x1080.png"
		row "$s-$a" "$img" "$PREP/prep-$a/seed:/seed:ro" "ACCT=$a" SEED_HOME=/seed ${files:+"$files"}
	done
done
[ -e "$OUT/green-image-own/home" ] && row green-image-own-again "$NEW" "$OUT/green-image-own/home:/seed:ro" ACCT=image-own SEED_HOME=/seed
echo done > "$OUT/done"
