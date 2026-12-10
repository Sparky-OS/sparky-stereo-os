#!/bin/bash
# rows-step3.sh OUT: continuation 2, step 3, Stereo Variety by wallpaper type. Red: vr677-rig:published2 (Variety
# +stereo3d2, Stereo Image 0.1.1-2) and vr677-rig:v3 (Variety +stereo3d3, the staged generation that was never
# published); green: vr677-rig:final (Variety +stereo3d4, Stereo Image 0.1.1-3, sparky-stereo-look 20261210.677). Per
# desktop type (Stereo Image, Plasma's Image) and output (3D: the screen in its side by side twin; 2D), Variety sets
# (`variety --set`) the two Commons pairs its own Commons source saved in the row (commons-save.py: the parallel and the
# cross-eye category), a package's pair (contents/stereo/7680x2160.pns) and that package's flat picture at the screen's
# size. One fresh login each (types.sh) on the AMD card's render node, bounded at 60 s; OUT/rows.tsv gets each row's exit
# code and UTC start and end. Environment as run-case.sh (DOCKER_HOST, CONTAINER_IDS, PREFIX).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd)
NODE=/dev/dri/renderD128
QUIET='kv["change_on_start"] = "False"; kv["change_enabled"] = "False"; kv["internet_enabled"] = "False"'
ART=/usr/share/wallpapers/SparkyStereoAvogadroCaffeine/contents
C=/home/person/.config/variety/Downloaded/wikimedia_commons_stereo
FILES="$C/Rig_parallel_pair.jpg $C/Rig_crosseye_pair.jpg $ART/stereo/7680x2160.pns $ART/images/1920x1080.png"
row() { local name=$1 img=$2; shift 2
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local t0; t0=$(date -u +%FT%TZ)
	RENDER_NODE=$NODE LIMIT=60 bash "$HERE/run-case.sh" "$img" "$OUT/$name" types.sh USER_SETUP=/lane/seed-account.sh \
		"SEED_EDITS=$QUIET" NO_AUTOSTART=1 "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" >> "$OUT/rows.tsv"
}
for out in 3d 2d; do
	s=(); [ "$out" = 3d ] && s=(STEREO_OUTPUT=1)
	for t in stereo:org.sparky.stereoimage image:org.kde.image; do
		for side in red:vr677-rig:published2 red3:vr677-rig:v3 green:vr677-rig:final; do
			row "${side%%:*}-$out-${t%%:*}" "${side#*:}" "${s[@]}" "WALLTYPE=${t#*:}" "FILES=$FILES"
		done
	done
done
echo done > "$OUT/done"
