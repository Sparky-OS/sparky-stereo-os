#!/bin/bash
# The real-driver camera rig (row 682): one boot of the guest with one package set, the named rows run in it, the logs kept.
# usage: rig.sh RUN SET ROW[:SECONDS]...
#   RUN   an empty folder for this boot (rows' outputs ROW.txt, the feeder's log, the guest's console and journal)
#   SET   published (the image's own) | staged (STAGE and KAMOSO61) | held (staged, then HELD) | probe (held, then PROBE)
#         | next (staged, then NEXT: a successor's packages over the staged set) | c7 (next, then C7: continuation 7's)
#         | c8 (next, then C8: continuation 8's)
#   ROW   a script in rows/ (rows/ROW.sh), run as root in the guest; SECONDS its limit (default 300)
# Environment: DOCKER_HOST, GUEST (guest-build.sh's output), IDS (file for container ids), PREFIX (default cm682b-), and the
# set folders STAGE, KAMOSO61, HELD, PROBE, NEXT, C7, C8 (host folders of .deb files, shared read only), X32 (a folder a row
# reads, never installed: the 32-bit client and its runtime packages, rows/client32.sh), and CAMERAS (2 gives the guest
# a second controller for a second camera, which rows plug in themselves: guest/gadget.sh plug 1).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
RUN=$(readlink -f "${1:?run folder}"); SET=${2:?set}; shift 2
mkdir -p "$RUN"
case $SET in
published) : >"$RUN/set.list" ;;
staged) printf 'stage\nkamoso61\n' >"$RUN/set.list" ;;
held) printf 'stage\nkamoso61\nheld\n' >"$RUN/set.list" ;;
probe) printf 'stage\nkamoso61\nheld\nprobe\n' >"$RUN/set.list" ;;
next) printf 'stage\nkamoso61\nnext\n' >"$RUN/set.list" ;;
c7) printf 'stage\nkamoso61\nnext\nc7\n' >"$RUN/set.list" ;;
c8) printf 'stage\nkamoso61\nnext\nc8\n' >"$RUN/set.list" ;;
*) echo "unknown set $SET" >&2; exit 2 ;;
esac
export RUN
export SET_stage=${STAGE:-} SET_kamoso61=${KAMOSO61:-} SET_held=${HELD:-} SET_probe=${PROBE:-} SET_next=${NEXT:-} SET_c7=${C7:-} SET_c8=${C8:-} SET_x32=${X32:-}
echo "${CAMERAS:-1}" >"$RUN/cameras"
stop() { bash "$here/guest-run.sh" stop >>"$RUN/rig.log" 2>&1 || true; }
trap stop EXIT
{ echo "set $SET, rows $*"; bash "$here/guest-run.sh" start; } >>"$RUN/rig.log" 2>&1
bash "$here/guest-run.sh" wait 400 >>"$RUN/rig.log" 2>&1 || { tail -n 40 "$RUN/console.log"; exit 1; }
for r in "$@"; do
	name=${r%%:*}; t=300; [ "$r" != "$name" ] && t=${r#*:}
	echo "== row $name $(date -u +%FT%TZ)" >>"$RUN/rig.log"
	rc=0
	bash "$here/gcmd.sh" "$name" "$t" <"$here/rows/$name.sh" >"$RUN/$name.txt" 2>&1 || rc=$?
	echo "== row $name ended $(date -u +%FT%TZ): $(tail -n1 "$RUN/$name.txt")" >>"$RUN/rig.log"
	[ "$rc" = 3 ] && { echo "the guest's kernel panicked: the rows after $name are not run" >>"$RUN/rig.log"; echo "done (panic) $(date -u +%FT%TZ)" >>"$RUN/rig.log"; exit 3; }
done
bash "$here/gcmd.sh" collect 60 >/dev/null 2>&1 <<'EOF' || true
cp /var/log/rig/feeder*.log /var/log/rig/gadget.log /results/ 2>/dev/null
journalctl -b --no-pager -o short-iso-precise >/results/journal.txt 2>&1
dmesg >/results/dmesg.txt 2>&1
EOF
echo "done $(date -u +%FT%TZ)" >>"$RUN/rig.log"
