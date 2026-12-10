#!/bin/bash
# rows-step2.sh OUT: continuation 2, step 2, the Stereo Image plugin red (vr677-rig:published2, 0.1.1-2+lc1) and green
# (vr677-rig:psw1, 0.1.1-3+lc1), with the published Stereo Variety setting each file as it is (`variety --set`): per
# output (3D: the screen in its side by side twin; 2D), group A (a package's 1920x1080 flat picture, the Commons
# cross-eye and parallel pairs, whose layout is only in Variety's sidecar since the published Variety cannot write into
# the file, the 2D control) and group B (make-pairs.py: JPS, PNS with sTER, top and bottom with only a sidecar word, MPO).
# One fresh login each (types.sh) on the AMD card's render node, bounded at 60 s; OUT/rows.tsv gets each row's exit
# code and UTC start and end. Environment as run-case.sh (DOCKER_HOST, CONTAINER_IDS, PREFIX); GROUPS_RUN="B" runs one group.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd)
NODE=/dev/dri/renderD128
QUIET='kv["change_on_start"] = "False"; kv["change_enabled"] = "False"; kv["internet_enabled"] = "False"'
ART=/usr/share/wallpapers/SparkyStereoAvogadroCaffeine/contents
C=/home/person/.config/variety/Downloaded/wikimedia_commons_stereo
P=/home/person/pairs
GA="$ART/images/1920x1080.png $C/Rig_crosseye_pair.jpg $C/Rig_parallel_pair.jpg $P/flat.jpg"
GB="$P/pair.jps $P/pair.pns $P/pair-tb.jpg $P/pair.mpo"
row() { local name=$1 img=$2; shift 2
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local t0; t0=$(date -u +%FT%TZ)
	RENDER_NODE=$NODE LIMIT=60 bash "$HERE/run-case.sh" "$img" "$OUT/$name" types.sh USER_SETUP=/lane/seed-account.sh \
		"SEED_EDITS=$QUIET" WALLTYPE=org.sparky.stereoimage "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" >> "$OUT/rows.tsv"
}
for out in 3d 2d; do
	s=(); [ "$out" = 3d ] && s=(STEREO_OUTPUT=1)
	for side in red:vr677-rig:published2 green:vr677-rig:psw1; do
		case " ${GROUPS_RUN:-A B} " in *" A "*) row "${side%%:*}-$out-A" "${side#*:}" "${s[@]}" "FILES=$GA" ;; esac
		case " ${GROUPS_RUN:-A B} " in *" B "*) row "${side%%:*}-$out-B" "${side#*:}" "${s[@]}" "FILES=$GB" ;; esac
	done
done
echo done > "$OUT/done"
