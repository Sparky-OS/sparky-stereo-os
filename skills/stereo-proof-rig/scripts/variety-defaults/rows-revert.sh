#!/bin/bash
# rows-revert.sh OUT NAME IMAGE [VAR=VALUE...]: one row of revert-trace.sh (continuation 7) in a fresh container on the
# AMD card's render node, bounded at LIMIT seconds (default 100: the scenario's waits add up past 60); plasmashell's
# setWallpaper lines are on (kde.plasmashell debug) with a time on every Qt message. OUT/rows.tsv: exit code, UTC start
# and end. STEREO_OUTPUT=1 among the variables for a 3D output.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(mkdir -p "$1" && cd "$1" && pwd); name=$2 img=$3; shift 3
NODE=${NODE:-/dev/dri/renderD128}
QUIET='kv["change_on_start"] = "False"; kv["change_enabled"] = "False"; kv["internet_enabled"] = "False"'
[ -e "$OUT/$name" ] && { echo "skip $name (exists)"; exit 0; }
t0=$(date -u +%FT%TZ)
RUN_MOUNTS="$HERE/flat-pictures:/pics:ro ${EXTRA_MOUNTS:-}" RENDER_NODE=$NODE LIMIT=${LIMIT:-100} bash "$HERE/run-case.sh" "$img" "$OUT/$name" revert-trace.sh \
	USER_SETUP=/lane/seed-account.sh "SEED_EDITS=$QUIET" PIC=flat-ultrawide-3440x1440.jpg \
	"QT_LOGGING_RULES=kde.plasmashell.debug=true" "QT_MESSAGE_PATTERN=%{time yyyy-MM-ddThh:mm:ss.zzz} %{category} %{message}" "$@" > /dev/null 2>&1
rc=$?
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$img" "$rc" "$t0" "$(date -u +%FT%TZ)" "$NODE" "$*" >> "$OUT/rows.tsv"
echo "$name $img exit $rc"
