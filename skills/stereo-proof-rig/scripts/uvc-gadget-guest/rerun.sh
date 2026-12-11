#!/bin/bash
# Row 682, continuation 5: every boot of the hand-back, on a reviewer's own socket, prefix and output folder.
# usage: DOCKER_HOST=unix:///path/to/your.sock PREFIX=yours- OUT=/an/empty/folder bash rerun.sh [BOOT...]
# BOOT is any of: smoke published staged closewatch held probe-a passlog (default: all, in that order; about 75 minutes).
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
mkdir -p "$OUT/runs"
export PREFIX IDS=$OUT/container-ids GUEST=$OUT/guest BASE=${PREFIX}base:testing-20261126
docker image inspect "$BASE" >/dev/null 2>&1 ||
	docker tag debian@sha256:997c04a52349d8976ccf776203074a1b4234bdae09b678917c9a73e34f1d1669 "$BASE"
[ -e "$GUEST/root.ext4" ] || bash "$here/guest-build.sh" "$GUEST" "$KDEB" "$TREE"
# probe A: the held builds with the Camera page 0.1.5's WirePlumber rule written as a bare word (its quoted name is not found)
PA=$OUT/probe-a
F=usr/share/wireplumber/wireplumber.conf.d/60-sparky-stereo-camera.conf
if [ ! -e "$PA/root/$F" ]; then
	x=$(mktemp -d)
	dpkg-deb -x "$HELD/sparky-stereo-camera_0.1.5+lc1_amd64.deb" "$x"
	mkdir -p "$PA/root/$(dirname "$F")"
	sed 's#name = "sparky-stereo-camera/create-node.lua"#name = sparky-stereo-camera/create-node.lua#' "$x/$F" >"$PA/root/$F"
	rm -rf -- "$x"
fi
boot() { # boot NAME SET ROW...
	local n=$1 s=$2; shift 2
	echo "== $n ($s): $* $(date -u +%FT%TZ)"
	bash "$here/rig.sh" "$OUT/runs/$n" "$s" "$@" || echo "   $n ended with $?"
	grep -hE '^(PASS|FAIL|GAP)' "$OUT/runs/$n"/*.txt 2>/dev/null | cut -c1-200 | sed 's/^/   /'
}
for b in ${*:-smoke published staged closewatch held probe-a passlog}; do
	case $b in
	smoke) boot smoke published smoke:400 ;;
	published) boot published published probes:600 modes:900 rules:400 page:400 kamoso:400 ;;
	staged) KERNEL_EXTRA="slub_debug=FZPU kfence.sample_interval=5 page_poison=1" boot staged staged probes:600 modes:900 rules:400 page:400 kamoso:400 ;;
	closewatch) boot closewatch staged closewatch:200 ;;
	held) boot held held wpnode:120 ;;
	probe-a) PROBE=$PA boot probe-a probe probes:600 convert:1800 kamoso:400 ;;
	passlog) PROBE=$PA boot passlog probe passlog:600 ;;
	*) echo "unknown boot $b" >&2; exit 2 ;;
	esac
done
