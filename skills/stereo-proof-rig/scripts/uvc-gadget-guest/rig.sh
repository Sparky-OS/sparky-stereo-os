#!/bin/bash
# The real-driver camera rig (row 682): one boot of the guest with one package set, the named rows run in it, the logs kept.
# usage: rig.sh RUN SET ROW[:SECONDS]...
# Exit status: 0 when every row ran; 2 when the kit is not whole (kit-check.sh, before the guest starts); 3 when the guest's
# kernel panicked; 4 when the probes row failed (the boot stops there, with its reason in rig.log and on standard error).
#   RUN   an empty folder for this boot (rows' outputs ROW.txt, the feeder's log, the guest's console and journal)
#   SET   published (the image's own) | staged (STAGE and KAMOSO61) | held (staged, then HELD) | probe (held, then PROBE)
#         | next (staged, then NEXT: a successor's packages over the staged set) | c7 (next, then C7: continuation 7's)
#         | c8 (next, then C8: continuation 8's)
#         | c9 (C9 alone over the image: continuation 9's packages over the published set, which carries the staged set
#           of the earlier continuations since round r1211a)
#         | c9probe (c9, then PROBE: a probe's root/ laid over the guest's root, its libspa-*.so over the installed ones)
#         | c12 (c9probe, then C12: continuation 12's packages over continuation 11's, which are given as PROBE)
#   ROW   a script in rows/ (rows/ROW.sh), run as root in the guest; SECONDS its limit (default 300)
# Environment: DOCKER_HOST, GUEST (guest-build.sh's output), IDS (file for container ids), PREFIX (default cm682b-), and the
# set folders STAGE, KAMOSO61, HELD, PROBE, NEXT, C7, C8, C9, C12 (host folders of .deb files, shared read only), X32 (a folder a
# row reads, never installed: the 32-bit client and its runtime packages, rows/client32.sh), DBG (a folder of debug-symbol
# packages, never installed by the setup: a row that runs a program under gdb installs those matching the installed
# versions, rows/kamosoeffect.sh), and CAMERAS (2 gives the guest a second controller for a second camera, which rows plug
# in themselves: guest/gadget.sh plug 1).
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
c9) printf 'c9\n' >"$RUN/set.list" ;;
c9probe) printf 'c9\nprobe\n' >"$RUN/set.list" ;;
c12) printf 'c9\nprobe\nc12\n' >"$RUN/set.list" ;;
*) echo "unknown set $SET" >&2; exit 2 ;;
esac
export RUN
# the whole kit, before the guest starts (kit-check.sh names what is missing)
bash "$here/kit-check.sh" "$@" || exit 2
export SET_stage=${STAGE:-} SET_kamoso61=${KAMOSO61:-} SET_held=${HELD:-} SET_probe=${PROBE:-} SET_next=${NEXT:-} SET_c7=${C7:-} SET_c8=${C8:-} SET_c9=${C9:-} SET_c12=${C12:-} SET_x32=${X32:-} SET_dbg=${DBG:-}
echo "${CAMERAS:-1}" >"$RUN/cameras"
stop() { bash "$here/guest-run.sh" stop >>"$RUN/rig.log" 2>&1 || true; }
trap stop EXIT
{ echo "set $SET, rows $*"; bash "$here/guest-run.sh" start; } >>"$RUN/rig.log" 2>&1
bash "$here/guest-run.sh" wait 400 >>"$RUN/rig.log" 2>&1 || { tail -n 40 "$RUN/console.log"; exit 1; }
probes_failed=""
for r in "$@"; do
	name=${r%%:*}; t=300; [ "$r" != "$name" ] && t=${r#*:}
	echo "== row $name $(date -u +%FT%TZ)" >>"$RUN/rig.log"
	rc=0
	bash "$here/gcmd.sh" "$name" "$t" <"$here/rows/$name.sh" >"$RUN/$name.txt" 2>&1 || rc=$?
	echo "== row $name ended $(date -u +%FT%TZ): $(tail -n1 "$RUN/$name.txt")" >>"$RUN/rig.log"
	[ "$rc" = 3 ] && { echo "the guest's kernel panicked: the rows after $name are not run" >>"$RUN/rig.log"; echo "done (panic) $(date -u +%FT%TZ)" >>"$RUN/rig.log"; exit 3; }
	# the rows after a failed probes row that need a probe (qt-probe, kcm-probe) would only say GAP: the boot stops with its
	# reason (the main session's review of continuation 8: a kit without virtual-camera/ gave 12 GAP rows and went on)
	if [ "$name" = probes ] && [ "$(tail -n1 "$RUN/probes.txt")" != "[probes: exit 0]" ]; then
		probes_failed="the probes row failed ($(tail -n1 "$RUN/probes.txt")): $(tail -n 4 "$RUN/probes.txt" | head -n 3 | tr '\n' ' ' | cut -c1-300); the rows after it are not run"
		echo "$probes_failed" >>"$RUN/rig.log"
		echo "$probes_failed" >&2
		break
	fi
done
bash "$here/gcmd.sh" collect 60 >/dev/null 2>&1 <<'EOF' || true
cp /var/log/rig/feeder*.log /var/log/rig/gadget.log /results/ 2>/dev/null
journalctl -b --no-pager -o short-iso-precise >/results/journal.txt 2>&1
dmesg >/results/dmesg.txt 2>&1
EOF
if [ -n "$probes_failed" ]; then
	echo "done (the probes row failed) $(date -u +%FT%TZ)" >>"$RUN/rig.log"
	exit 4
fi
echo "done $(date -u +%FT%TZ)" >>"$RUN/rig.log"
