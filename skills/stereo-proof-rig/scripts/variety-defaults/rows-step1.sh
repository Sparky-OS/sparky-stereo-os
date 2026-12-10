#!/bin/bash
# rows-step1.sh IMAGE OUT: continuation 1, step 1, on the published set: per wallpaper type (the new account's own, and
# the edition's Stereo Image), per output (3D: the screen in its side by side twin; 2D) and per group of files, one
# fresh login (types.sh). Every row composites on the AMD card's render node and is bounded at 60 s by `timeout` (the
# container's command); its UTC start and end go to OUT/rows.tsv with its exit code. One row at a time.
# Environment as run-case.sh (DOCKER_HOST, CONTAINER_IDS, PREFIX).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); IMG=$1; OUT=$(mkdir -p "$2" && cd "$2" && pwd)
NODE=/dev/dri/renderD128
# an account that ran Stereo Variety before, with no change of its own at start or by the clock and no downloads, so
# the only wallpaper changes are the row's own `variety --set`; Plasma's side is the new account's, from /etc/skel
QUIET='kv["change_on_start"] = "False"; kv["change_enabled"] = "False"; kv["internet_enabled"] = "False"'
ART=/usr/share/wallpapers/SparkyStereoAvogadroCaffeine/contents
C=/home/person/.config/variety/Downloaded/wikimedia_commons_stereo
G1="$ART/stereo/7680x2160.pns $ART/images/1920x1080.png $ART/images/3840x2160.png"
G2="$C/Rig_crosseye_pair.jpg $C/Rig_parallel_pair.jpg /home/person/pairs/flat.jpg"
row() { local name=$1; shift
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local t0; t0=$(date -u +%FT%TZ)
	RENDER_NODE=$NODE LIMIT=60 bash "$HERE/run-case.sh" "$IMG" "$OUT/$name" types.sh USER_SETUP=/lane/seed-account.sh \
		"SEED_EDITS=$QUIET" "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$IMG" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" >> "$OUT/rows.tsv"
}
for out in 3d 2d; do
	s=(); [ "$out" = 3d ] && s=(STEREO_OUTPUT=1)
	row "own-$out-art" "${s[@]}" "FILES=$G1"
	row "own-$out-pairs" "${s[@]}" "FILES=$G2"
	row "stereoimage-$out-art" "${s[@]}" WALLTYPE=org.sparky.stereoimage "FILES=$G1"
	row "stereoimage-$out-pairs" "${s[@]}" WALLTYPE=org.sparky.stereoimage "FILES=$G2"
done
echo done > "$OUT/done"
