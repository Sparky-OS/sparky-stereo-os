#!/bin/bash
# Row 682, continuations 5 to 12: every boot of the hand-back, on a reviewer's own socket, prefix and output folder.
# usage: DOCKER_HOST=unix:///path/to/your.sock PREFIX=yours- OUT=/an/empty/folder bash rerun.sh [BOOT...]
# BOOT is any of: mem-published mem-c10 mem-c11 mem-c11-nosuspend mem-c12 effect-published effect-c10 effect-c11 effect-c12
# geo-published geo-c10 geo-c11 geo-c12 catch-c10 (the default since continuation 12, in that order; about an hour and a half),
# continuation 11's refuse-published refuse-c11 count-published-A count-c10-A count-c11-A count-published-B count-c10-B
# count-c11-B count-published-C count-c10-C count-c11-C count-published-D count-c10-D count-c11-D c11-oneprocessor (about
# two and a half hours), continuation 10's published c8-streamoff
# c10-stall-red c10 c10-stall c10-closewatch c10-oneprocessor, and the earlier continuations' boots: c9
# c9-closewatch smoke staged staged-closewatch c8
# c8-closewatch stage-c2 closewatch-c2 held probe-a passlog next closewatch-next probe-b (the staged and c8 boots install
# the earlier stages over r1208a's own set: run them with TREE=/var/lib/sparky-lanes/sparky-repo-r1208a and an OUT of
# their own, since the guest is built from TREE).
#   continuation 12 (the crash of Kamoso's camera thread at the effect step; the guest from TREE, r1212a): mem-SET,
#     rows/memptrhold.sh (a frame held downstream in the streaming thread while the pipeline goes to PAUSED, then read in
#     place, ten cycles at four processors): published (DmaBuf buffers, green), c10 and c11 (MemPtr buffers, red: the held
#     frame's memory unmapped at the release, and the read faults), c11-nosuspend (rows/nosuspend.sh first: the camera
#     node without node.suspend-on-idle, the control), c12 (stage-c12 over stage-c10 and stage-c11: PipeWire +stereo3d13,
#     green: the frame is a copy);
#     effect-SET and geo-SET, rows/kamosoeffect.sh in a guest of one processor at the state never: Kamoso's effect step 40
#     times in one boot (effect: Grayscale and Hue -0.5 in turn; geo: Bulge and Kaleidoscope, which read their input frame
#     for the whole of each frame's processing), each crash with the kernel's line; catch-SET, geo's boot under gdb with the
#     debug symbols (DBG, assembled from TREE and the stages into OUT/dbg) and the client node's log: the faulting thread's
#     stack and every buffer removal and unmapping timed (catch-c10 caught it at choice 38 on 2026-12-12; catch-c11 with
#     Grayscale and Hue ran 20 choices without a crash). Read them with kamoso-effect-count.py RUN...
#   continuation 11 (Kamoso's recording loop; the guest is built from TREE, r1212a by default, whose camera set is
#     r1211a's): refuse-published and refuse-c11, the rows/kamosorefuse.sh row (a recording start Kamoso refuses on purpose,
#     every time) on the published set (red: Kamoso +stereo3d2 toggles until its QML overflows) and on stage-c10 with stage-c11
#     over it (green: Kamoso +stereo3d3 says why once); count-SET-A to -D, rows/kamosorepeat.sh in four boots per set, six
#     Kamoso runs each (A begins with never, B with yuyv720, C with mjpg720, D runs the kamoso row's three starts first), with
#     GStreamer's pipewiresrc log at debug level (read the boots with kamoso-count.py: loops, 30 s freezes, photos, videos);
#     SET published (red), c10 (stage-c10 over it, red) and c11 (stage-c10 with stage-c11 over it, green); c11-oneprocessor,
#     rows/kamosocpu.sh in a guest of one processor (each thread's processor time while Kamoso runs at MJPG 2592x1944).
#   published (continuation 9): round r1211a's own set, which carries what the staged boot used to install (PipeWire
#     +stereo3d4 with its codec, Qt Multimedia +stereo3d22, the Camera page 0.1.6, Kamoso +stereo3d2): every kind of
#     program, the stream-off, a program right after another (quickrestart: red where the first program named a mode of
#     its own) and a dropped frame said (dropped: red, the page 0.1.6 says nothing).
#   c8-streamoff: stage-c8b (PipeWire +stereo3d8, the Camera page 0.1.7) over the published set, the stream-off's red
#     control (the camera streams five seconds after its last program).
#   c10-stall-red (continuation 10): stage-c8b with PipeWire's node.suspend-on-idle by a rule (rows/suspendidle.sh) and
#     Kamoso in the never state under PipeWire's debug log (rows/stalllog.sh): the stall's red control, every Kamoso link
#     after its first negotiating for seconds (read pw-stall.log.gz with continuation 10's stall-log.py); c10-stall: the same
#     rows on stage-c10, the green (each link in well under a second).
#   c10: stage-c10 (C10: PipeWire +stereo3d11 on both architectures, its AAC codec, the Camera page 0.1.8 whose hook makes
#     the camera's node with node.suspend-on-idle) over the published set: every row of the c9 boot; c10-closewatch: a second
#     camera and the kernel's memory checks (closewatch, unplug, convert); c10-oneprocessor: the stop's rows and Kamoso in a
#     guest of one processor (GUEST_SMP=1), the proof that the stop does not depend on a program's speed.
#   c9: stage-c9 (C9: PipeWire +stereo3d10 on both architectures, its AAC codec, the Camera page 0.1.8) over the published
#     set: every row of the c8 boot, quickrestart and dropped; c9-closewatch: the same with a second camera and the kernel's
#     memory checks (closewatch, unplug, convert).
#   staged: the row's staged camera set (STAGE with NEXT over it: PipeWire +stereo3d4, Qt Multimedia +stereo3d22, the Camera
#     page 0.1.6), every kind of program in the three states; c8: continuation 8's packages (C8) over it (PipeWire
#     +stereo3d8 with its converter on amd64 and none on i386, the Camera page 0.1.7 with its WirePlumber hook), with a
#     32-bit client (X32, rows/client32.sh), the copy's buffer size (rows/framesize.sh) and the time to the camera's
#     stream-off after the last program (rows/streamoff.sh, also in published and staged); c7: continuation 7's (C7,
#     PipeWire +stereo3d6); the -closewatch boots add a second camera, and c8-closewatch and c7-closewatch run with the
#     kernel's memory checks on.
#   stage-c2 and closewatch-c2: STAGE alone (continuation 2's set); next and closewatch-next: continuation 6's; held,
#     probe-a, passlog and probe-b: the earlier probes (PROBEB holds root/ and libspa-*.so, see pw-plugin-build.sh).
# The exit status is 0 when every boot ran its rows to the end, 1 when a boot did not (the guest not ready, a kernel panic,
# a row's limit, a failed probes row, which stops its boot), 2 when the kit is not whole (checked before anything: the
# guest reads the whole stereo-proof-rig/scripts folder, so take that folder of the branch, not uvc-gadget-guest alone). Rows print PASS, FAIL or GAP; the FAIL rows of the published, staged-closewatch and held boots are the red
# controls the hand-back names, so the rows are read, not the exit status, to tell red from green.
# The Debian testing base is the amd64 image by digest (sha256:997c04a5...), tagged PREFIXbase:testing-20261126; nothing is
# pulled. The published tree, the stage, the held builds and Kamoso's stage are read from their folders below.
set -euo pipefail
: "${DOCKER_HOST:?your socket}" "${PREFIX:?your prefix, for example rv682-}" "${OUT:?an empty output folder}"
here=$(cd "$(dirname "$0")" && pwd)
TREE=${TREE:-/var/lib/sparky-lanes/sparky-repo-r1212a}
KDEB=${KDEB:-$TREE/pool/main/l/linux-stereo-base/linux-image-7.3.7-stereo3d19_7.3.7-19+lc1_amd64.deb}
export STAGE=${STAGE:-/var/lib/sparky-lanes/camera-mode-682/stage}
export KAMOSO61=${KAMOSO61:-/var/lib/sparky-lanes/stereo-integrations-61/stage/kamoso}
export HELD=${HELD:-/var/lib/sparky-lanes/camera-mode-682/c3/held}
export NEXT=${NEXT:-/var/lib/sparky-lanes/camera-mode-682/stage-c6}
export C7=${C7:-/var/lib/sparky-lanes/camera-mode-682/stage-c7}
export C8=${C8:-/var/lib/sparky-lanes/camera-mode-682/stage-c8b}
export C9=${C9:-/var/lib/sparky-lanes/camera-mode-682/stage-c9}
C10=${C10:-/var/lib/sparky-lanes/camera-mode-682/stage-c10}
C11=${C11:-/var/lib/sparky-lanes/camera-mode-682/stage-c11}
C12=${C12:-/var/lib/sparky-lanes/camera-mode-682/stage-c12}
# the 32-bit client and its runtime packages (client32/x32-prepare.sh makes the folder from the i386 build); read by
# rows/client32.sh only
export X32=${X32:-/var/lib/sparky-lanes/camera-mode-682/c10/x32}
PROBEB=${PROBEB:-/var/lib/sparky-lanes/camera-mode-682/c6/probe-b}
# the whole kit first: every folder the guest reads, and every row the boots name (kit-check.sh)
bash "$here/kit-check.sh" smoke probes modes rules page kamoso qtmeta convert unplug wpfallback client32 framesize streamoff \
	quickrestart dropped kamosocap closewatch wpnode passlog suspendidle stalllog idlelog idlegaps kamosorepeat kamosorefuse \
	kamosocpu kamosoeffect memptrhold nosuspend || exit 2
mkdir -p "$OUT/runs"
export PREFIX IDS=$OUT/container-ids GUEST=$OUT/guest BASE=${PREFIX}base:testing-20261126
docker image inspect "$BASE" >/dev/null 2>&1 ||
	docker tag debian@sha256:997c04a52349d8976ccf776203074a1b4234bdae09b678917c9a73e34f1d1669 "$BASE"
[ -e "$GUEST/root.ext4" ] || bash "$here/guest-build.sh" "$GUEST" "$KDEB" "$TREE"
# probe A: the held builds with the Camera page 0.1.5's WirePlumber rule written as a bare word (its quoted name is not found);
# the one file is read out of the package, no folder is unpacked
PA=$OUT/probe-a
F=usr/share/wireplumber/wireplumber.conf.d/60-sparky-stereo-camera.conf
if [ ! -e "$PA/root/$F" ]; then
	mkdir -p "$PA/root/$(dirname "$F")"
	dpkg-deb --fsys-tarfile "$HELD/sparky-stereo-camera_0.1.5+lc1_amd64.deb" | tar -xO "./$F" |
		sed 's#name = "sparky-stereo-camera/create-node.lua"#name = sparky-stereo-camera/create-node.lua#' >"$PA/root/$F"
fi
ended=()
count() { cat "$OUT/runs/$1"/*.txt 2>/dev/null | grep -cE "^$2" || true; }
boot() { # boot NAME SET ROW...: one boot; its rows' verdicts printed; a boot that did not run to its end is counted
	local n=$1 s=$2 rc=0
	shift 2
	echo "== $n ($s): $* $(date -u +%FT%TZ)"
	bash "$here/rig.sh" "$OUT/runs/$n" "$s" "$@" || rc=$?
	[ "$rc" = 0 ] || { echo "   $n ended with $rc"; ended+=("$n:$rc"); }
	# a boot whose rows print no verdict is not an error of this script (grep exits 1 when nothing matches, and pipefail
	# made that the boot's status: continuation 5's script stopped after its first boot)
	{ grep -hE '^(PASS|FAIL|GAP)' "$OUT/runs/$n"/*.txt 2>/dev/null || true; } | cut -c1-200 | sed 's/^/   /'
	echo "   $n: $(count "$n" PASS) PASS, $(count "$n" FAIL) FAIL, $(count "$n" GAP) GAP"
}
# continuation 11: a boot of kamosorepeat with its order and GStreamer's log written into the run folder first
kboot() { # kboot NAME SET ORDER ROW...
	local n=$1 st=$2 o=$3
	shift 3
	mkdir -p "$OUT/runs/$n"
	echo "$o" >"$OUT/runs/$n/kamoso-order"
	echo "pipewiresrc:5,GST_STATES:4" >"$OUT/runs/$n/kamoso-gst-debug"
	case $st in
	published) boot "$n" published "$@" ;;
	c10) C9=$C10 boot "$n" c9 "$@" ;;
	c11) C9=$C10 PROBE=$C11 boot "$n" c9probe "$@" ;;
	esac
}
# continuation 12: a boot of kamosoeffect (Kamoso's effect step) or memptrhold with its settings written into the run
# folder first; SET published, c10 (stage-c10 over it), c11 (stage-c10 with stage-c11 over it) or c12 (stage-c12 over both)
sboot() { # sboot NAME SET ROW...
	local n=$1 st=$2
	shift 2
	case $st in
	published) boot "$n" published "$@" ;;
	c10) C9=$C10 boot "$n" c9 "$@" ;;
	c11) C9=$C10 PROBE=$C11 boot "$n" c9probe "$@" ;;
	c12) C9=$C10 PROBE=$C11 C12=$C12 boot "$n" c12 "$@" ;;
	esac
}
eboot() { # eboot NAME SET AT1 AT2 [gdb]: Kamoso's effect step 40 times in a guest of one processor, state never
	local n=$1 st=$2
	mkdir -p "$OUT/runs/$n"
	echo never >"$OUT/runs/$n/kamoso-effect-state"
	echo 40 >"$OUT/runs/$n/kamoso-effects"
	echo "pipewiresrc:5,GST_STATES:4" >"$OUT/runs/$n/kamoso-gst-debug"
	echo "$3" >"$OUT/runs/$n/kamoso-effect-at"
	echo "$4" >"$OUT/runs/$n/kamoso-effect2-at"
	if [ "${5:-}" = gdb ]; then
		echo "mod.client-node:4" >"$OUT/runs/$n/kamoso-pw-debug"
		: >"$OUT/runs/$n/kamoso-gdb"
	fi
	GUEST_SMP=1 sboot "$n" "$st" kamosoeffect:2700
}
mboot() { # mboot NAME SET [nosuspend]: memptrhold, ten cycles at four processors, state never
	local n=$1 st=$2
	mkdir -p "$OUT/runs/$n"
	echo never >"$OUT/runs/$n/memptr-state"
	echo 10 >"$OUT/runs/$n/memptr-cycles"
	if [ "${3:-}" = nosuspend ]; then sboot "$n" "$st" nosuspend:120 memptrhold:900; else sboot "$n" "$st" memptrhold:900; fi
}
# the debug symbols of every set's builds, for the gdb boot: from the published tree and the stages, copied (never linked)
DBG=$OUT/dbg
mkdir -p "$DBG"
for f in $(find "$TREE/pool/main/g/gst-plugins-good1.0-dmo" "$TREE/pool/main/k/kamoso" "$TREE/pool/main/p/pipewire" "$C10" "$C11" "$C12" \
	-maxdepth 1 \( -name 'gstreamer1.0-plugins-good-dbgsym_*_amd64.deb' -o -name 'gstreamer1.0-qt6-dbgsym_*_amd64.deb' \
	-o -name 'kamoso-dbgsym_*_amd64.deb' -o -name 'gstreamer1.0-pipewire-dbgsym_*_amd64.deb' \
	-o -name 'libpipewire-0.3-0t64-dbgsym_*_amd64.deb' -o -name 'libpipewire-0.3-modules-dbgsym_*_amd64.deb' \) 2>/dev/null); do
	[ -e "$DBG/$(basename "$f")" ] || cp "$f" "$DBG/"
done
export DBG
KA="never yuyv720 mjpg720 never yuyv720 mjpg720"
KB="yuyv720 mjpg720 never yuyv720 mjpg720 never"
KC="mjpg720 never yuyv720 mjpg720 never yuyv720"
MEMCHECK="slub_debug=FZPU kfence.sample_interval=5 page_poison=1"
# kamosocap last: at the largest mode its guest can run out of memory, and a guest out of memory runs no row after it
ALL="probes:600 modes:900 rules:400 page:400 kamoso:400 qtmeta:300 convert:1800 unplug:300 wpfallback:600"
for b in ${*:-mem-published mem-c10 mem-c11 mem-c11-nosuspend mem-c12 effect-published effect-c10 effect-c11 effect-c12 geo-published geo-c10 geo-c11 geo-c12 catch-c10}; do
	case $b in
	mem-c11-nosuspend) mboot "$b" c11 nosuspend ;;
	mem-*) mboot "$b" "${b#mem-}" ;;
	effect-*) eboot "$b" "${b#effect-}" "177 610" "60 525" ;;
	geo-*) eboot "$b" "${b#geo-}" "177 260" "177 525" ;;
	catch-*) eboot "$b" "${b#catch-}" "177 260" "177 525" gdb ;;
	refuse-published) boot refuse-published published kamosorefuse:400 ;;
	refuse-c11) C9=$C10 PROBE=$C11 boot refuse-c11 c9probe kamosorefuse:400 ;;
	count-*-A) kboot "$b" "$(echo "$b" | cut -d- -f2)" "$KA" kamosorepeat:2400 ;;
	count-*-B) kboot "$b" "$(echo "$b" | cut -d- -f2)" "$KB" kamosorepeat:2400 ;;
	count-*-C) kboot "$b" "$(echo "$b" | cut -d- -f2)" "$KC" kamosorepeat:2400 ;;
	count-*-D) kboot "$b" "$(echo "$b" | cut -d- -f2)" "$KA" kamoso:400 kamosorepeat:2400 ;;
	c11-oneprocessor) C9=$C10 PROBE=$C11 GUEST_SMP=1 boot c11-oneprocessor c9probe kamosocpu:1200 ;;
	smoke) boot smoke published smoke:400 ;;
	published) boot published published probes:600 modes:900 rules:400 page:400 kamoso:400 qtmeta:300 streamoff:300 quickrestart:600 dropped:300 ;;
	# the stream-off's red control: stage-c8b over the published set (C9 points at stage-c8b for this boot only)
	c8-streamoff) C9=$C8 boot c8-streamoff c9 streamoff:300 quickrestart:600 ;;
	c10-stall-red) C9=$C8 boot c10-stall-red c9 suspendidle:120 stalllog:900 ;;
	c10-stall) C9=$C10 boot c10-stall c9 stalllog:900 ;;
	# shellcheck disable=SC2086
	c10) C9=$C10 boot c10 c9 $ALL client32:300 framesize:300 idlelog:120 streamoff:300 quickrestart:600 dropped:300 kamosocap:1800 idlegaps:120 ;;
	c10-closewatch) C9=$C10 CAMERAS=2 KERNEL_EXTRA="$MEMCHECK" boot c10-closewatch c9 closewatch:400 unplug:300 convert:1800 ;;
	c10-oneprocessor) C9=$C10 GUEST_SMP=1 boot c10-oneprocessor c9 idlelog:120 streamoff:600 quickrestart:900 modes:1800 kamosocap:2700 idlegaps:180 ;;
	# shellcheck disable=SC2086
	c9) boot c9 c9 $ALL client32:300 framesize:300 streamoff:300 quickrestart:600 dropped:300 kamosocap:900 ;;
	c9-closewatch) CAMERAS=2 KERNEL_EXTRA="$MEMCHECK" boot c9-closewatch c9 closewatch:400 unplug:300 convert:1800 ;;
	# shellcheck disable=SC2086
	# client32 here is the red control of continuation 8's 32-bit row (no converter on the staged set)
	staged) boot staged next $ALL client32:300 streamoff:300 kamosocap:900 ;;
	staged-closewatch) CAMERAS=2 boot staged-closewatch next closewatch:400 ;;
	# shellcheck disable=SC2086
	c7) boot c7 c7 $ALL kamosocap:900 ;;
	# shellcheck disable=SC2086
	c8) boot c8 c8 $ALL client32:300 framesize:300 streamoff:300 kamosocap:900 ;;
	c8-closewatch) CAMERAS=2 KERNEL_EXTRA="$MEMCHECK" boot c8-closewatch c8 closewatch:400 unplug:300 convert:1800 ;;
	c7-closewatch) CAMERAS=2 KERNEL_EXTRA="$MEMCHECK" boot c7-closewatch c7 closewatch:400 unplug:300 convert:1800 ;;
	stage-c2) KERNEL_EXTRA="$MEMCHECK" boot stage-c2 staged probes:600 modes:900 rules:400 page:400 kamoso:400 qtmeta:300 ;;
	closewatch-c2) CAMERAS=2 boot closewatch-c2 staged closewatch:400 ;;
	held) boot held held wpnode:120 ;;
	probe-a) PROBE=$PA boot probe-a probe probes:600 convert:1800 kamoso:400 ;;
	passlog) PROBE=$PA boot passlog probe passlog:600 ;;
	next) KERNEL_EXTRA="$MEMCHECK" boot next next probes:600 modes:900 rules:400 page:400 kamoso:400 qtmeta:300 ;;
	closewatch-next) CAMERAS=2 boot closewatch-next next closewatch:400 ;;
	probe-b) PROBE=$PROBEB boot probe-b probe probes:600 modes:900 convert:1800 kamoso:400 ;;
	*) echo "unknown boot $b" >&2; exit 2 ;;
	esac
done
if [ ${#ended[@]} -gt 0 ]; then
	echo "boots that did not run to their end: ${ended[*]}"
	exit 1
fi
echo "every boot ran its rows to the end"
