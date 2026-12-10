#!/bin/bash
# rows-typeproblem.sh OUT RED_IMAGE GREEN_IMAGE: continuation 4, step 1: the global theme names a wallpaper type that
# is not installed (each image has plasma-wallpaper-stereo-image removed). A new account logs in (English, then
# Brazilian Portuguese on the green image), with the second output added later in the English rows. One fresh
# container per row on the AMD card's render node, bounded at 60 s; OUT/rows.tsv: exit code, UTC start and end.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd)
NODE=${NODE:-/dev/dri/renderD128}
QUIET='kv["change_on_start"] = "False"; kv["change_enabled"] = "False"; kv["internet_enabled"] = "False"'
row() { local name=$1 img=$2; shift 2
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local t0; t0=$(date -u +%FT%TZ)
	RENDER_NODE=$NODE LIMIT=60 bash "$HERE/run-case.sh" "$img" "$OUT/$name" typeproblem.sh USER_SETUP=/lane/seed-account.sh \
		"SEED_EDITS=$QUIET" "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" >> "$OUT/rows.tsv"
	echo "$name $img exit $rc"
}
row red-C "$2" OUTPUTS=2 NEW_OUTPUT=1
row green-C "$3" OUTPUTS=2 NEW_OUTPUT=1
row green-pt_BR "$3" LOGIN_LANG=pt_BR.UTF-8
echo done > "$OUT/done"
