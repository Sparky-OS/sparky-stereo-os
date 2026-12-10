#!/bin/bash
# rows-notice.sh OUT RED_IMAGE GREEN_IMAGE: continuation 3, step 3, Stereo Variety's notice on a desktop of another
# wallpaper type names every type it can change. A new account's desktop set to Slideshow, Stereo Variety started at the
# login (slideshow.sh, no button pressed; the notice comes with Variety's change at its start), in English and Brazilian Portuguese, on each image; the notice's
# text is read from the session's notifications (notifications.txt). One fresh container per row on the AMD card's
# render node, bounded at 60 s; OUT/rows.tsv: exit code, UTC start and end.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd)
NODE=${NODE:-/dev/dri/renderD128}
row() { local name=$1 img=$2; shift 2
	[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; return; }
	local t0; t0=$(date -u +%FT%TZ)
	RENDER_NODE=$NODE LIMIT=60 bash "$HERE/run-case.sh" "$img" "$OUT/$name" slideshow.sh ANSWER=none CHANGES=0 "$@" > /dev/null 2>&1; local rc=$?
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" >> "$OUT/rows.tsv"
	echo "$name $img exit $rc"
}
for lang in C pt_BR; do
	row "red-$lang" "$2" LOGIN_LANG=$lang.UTF-8
	row "green-$lang" "$3" LOGIN_LANG=$lang.UTF-8
done
for d in "$OUT"/*/; do
	printf '%s\t' "$(basename "$d")"; grep -a -E 'Variety (can change|só consegue)' "$d/notifications.txt" | head -1 | sed 's/^ *string //'
done > "$OUT/notices.txt"
echo done > "$OUT/done"
