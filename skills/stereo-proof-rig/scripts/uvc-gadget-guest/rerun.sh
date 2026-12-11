#!/bin/bash
# Row 682, continuations 5 and 6: every boot of the hand-back, on a reviewer's own socket, prefix and output folder.
# usage: DOCKER_HOST=unix:///path/to/your.sock PREFIX=yours- OUT=/an/empty/folder bash rerun.sh [BOOT...]
# BOOT is any of: smoke published staged closewatch held probe-a passlog next closewatch-next probe-b (default: all, in that
# order; about two and a half hours). next and closewatch-next boot the staged set with NEXT's packages over it (continuation
# 6: the Camera page 0.1.6, Qt Multimedia +stereo3d22); probe-b boots the held builds with PROBEB's converter plugin and
# probe A's rule (continuation 6's engine probe: PROBEB holds root/ and libspa-videoconvert.so, see pw-plugin-build.sh).
# The exit status is 0 when every boot ran its rows to the end, 1 when a boot did not (the guest not ready, a kernel panic,
# a row's limit). Rows print PASS, FAIL or GAP; the FAIL rows of the published, staged-closewatch and held boots are the red
# controls the hand-back names, so the rows are read, not the exit status, to tell red from green.
# The Debian testing base is the amd64 image by digest (sha256:997c04a5...), tagged PREFIXbase:testing-20261126; nothing is
# pulled. The published tree, the stage, the held builds and Kamoso's stage are read from their folders below.
set -euo pipefail
: "${DOCKER_HOST:?your socket}" "${PREFIX:?your prefix, for example rv682-}" "${OUT:?an empty output folder}"
here=$(cd "$(dirname "$0")" && pwd)
TREE=${TREE:-/var/lib/sparky-lanes/sparky-repo-r1208a}
KDEB=${KDEB:-$TREE/pool/main/l/linux-stereo-base/linux-image-7.3.7-stereo3d19_7.3.7-19+lc1_amd64.deb}
export STAGE=${STAGE:-/var/lib/sparky-lanes/camera-mode-682/stage}
export KAMOSO61=${KAMOSO61:-/var/lib/sparky-lanes/stereo-integrations-61/stage/kamoso}
export HELD=${HELD:-/var/lib/sparky-lanes/camera-mode-682/c3/held}
export NEXT=${NEXT:-/var/lib/sparky-lanes/camera-mode-682/stage-c6}
PROBEB=${PROBEB:-/var/lib/sparky-lanes/camera-mode-682/c6/probe-b}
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
for b in ${*:-smoke published staged closewatch held probe-a passlog next closewatch-next probe-b}; do
	case $b in
	smoke) boot smoke published smoke:400 ;;
	published) boot published published probes:600 modes:900 rules:400 page:400 kamoso:400 qtmeta:300 ;;
	staged) KERNEL_EXTRA="slub_debug=FZPU kfence.sample_interval=5 page_poison=1" boot staged staged probes:600 modes:900 rules:400 page:400 kamoso:400 qtmeta:300 ;;
	closewatch) CAMERAS=2 boot closewatch staged closewatch:400 ;;
	held) boot held held wpnode:120 ;;
	probe-a) PROBE=$PA boot probe-a probe probes:600 convert:1800 kamoso:400 ;;
	passlog) PROBE=$PA boot passlog probe passlog:600 ;;
	next) KERNEL_EXTRA="slub_debug=FZPU kfence.sample_interval=5 page_poison=1" boot next next probes:600 modes:900 rules:400 page:400 kamoso:400 qtmeta:300 ;;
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
