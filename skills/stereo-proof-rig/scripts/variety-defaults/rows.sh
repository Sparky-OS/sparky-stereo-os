#!/bin/bash
# rows.sh OUT: the lane's session rows, one after another (never two at once): red on the published set
# (vr677-rig:published2), green on the same set with Variety 0.9.2-1+stereo3d3 (vr677-rig:newv2). Each row's exit code,
# start and end (UTC) and the station's load go to OUT/rows.tsv. Environment as run-case.sh.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd)
ONLINE_ON='sources[:] = ["True|" + s.split("|", 1)[1] if "|folder|" not in s else s for s in sources]; kv["internet_enabled"] = "True"'
SMALL='sources[:] = ["True|folder|" + home + "/Pictures/small"]; kv["min_size_enabled"] = "True"; kv["min_size"] = "100"; kv["internet_enabled"] = "False"'
row() { local name=$1 img=$2 scen=$3; shift 3
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local load; load=$(cut -d' ' -f1-3 /proc/loadavg)
	local t0; t0=$(date -u +%FT%TZ)
	bash "$HERE/run-case.sh" "$img" "$OUT/$name" "$scen" "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$load" >> "$OUT/rows.tsv"
}
P=vr677-rig:published2; N=vr677-rig:newv2
# the stereo rows: KWin on the AMD card's render node (ScreenShot2 needs one) and the screen in its 3D twin
ST=/dev/dri/renderD128
row red-firstlogin "$P" firstlogin.sh START_BY_HAND=1
row red-metered "$P" metered.sh USER_SETUP=/lane/seed-account.sh "SEED_EDITS=$ONLINE_ON" METERED_AT_START=metered
row red-slideshow "$P" slideshow.sh USER_SETUP=/lane/seed-account.sh SEED_EDITS= ANSWER=none CHANGES=3
row red-notice "$P" notice.sh USER_SETUP=/lane/seed-account.sh SEED_SMALL=30 "SEED_EDITS=$SMALL" STARTS=2
RENDER_NODE=$ST row red-stereo "$P" stereo.sh USER_SETUP=/lane/seed-account.sh SEED_EDITS= STEREO_OUTPUT=1
row green-firstlogin "$N" firstlogin.sh START_BY_HAND=0
row green-metered "$N" metered.sh METERED_AT_START=metered
row green-unmetered-first "$N" metered.sh METERED_AT_START=unmetered
row green-slideshow-use "$N" slideshow.sh ANSWER=use CHANGES=3
row green-slideshow-keep "$N" slideshow.sh ANSWER=keep CHANGES=3
row green-notice "$N" notice.sh USER_SETUP=/lane/seed-account.sh SEED_SMALL=30 "SEED_EDITS=$SMALL" STARTS=3
RUN_MOUNTS="$OUT/red-slideshow/home:/seed:ro" row green-existing "$N" firstlogin.sh SEED_HOME=/seed START_BY_HAND=1
RENDER_NODE=$ST row green-stereo "$N" stereo.sh STEREO_OUTPUT=1
# a first login kept 230 s: the change at start and after 180 s, the tray icon, the size of every picture set
LIMIT=480 row red-interval "$P" interval.sh START_BY_HAND=1
LIMIT=480 row green-interval "$N" interval.sh
for l in pl_PL pt_BR fr_FR de_DE es_ES ja_JP ko_KR zh_CN zh_TW; do
	row "green-lang-$l" "$N" firstlogin.sh LOGIN_LANG=$l.UTF-8 METERED_AT_START=metered AFTER=20
done
echo done > "$OUT/done"
