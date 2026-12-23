#!/bin/sh
# shots.sh RIG_IMAGE SETS EDITOR_FILE (host side): the screenshots of the flat set (row 1311), one fresh container of
# RIG_IMAGE per shot, as the user, no network, --ulimit core=1, the render node for Stereo KWin, each bounded by timeout,
# with the UTC start and end of each row in SETS/../shots-logs/rows-utc.txt. RIG_IMAGE has Stereo KWin, plasma-desktop,
# plasma-integration, breeze-icon-theme, Dolphin, Kate, Konsole and the proof rig's scripts' Python modules (skill
# stereo-proof-rig: its lessons for row 1311 say why each is needed). shot.sh, beside this script, takes each shot;
# EDITOR_FILE is the file Kate shows; SETS/flat is the folder Dolphin's "pictures" view shows (make it first). The pictures
# land in SETS/shots as shot-KIND-WxH.png, unmarked. Look at every one before it enters the set: a black desktop or a
# window without icons is a broken rig, not a case.
# Environment: KINDS (default: desktop editor files terminal; also details apps pictures), TWODESK (1, default: two
# 1920x1080 outputs captured as one picture), RENDER (default /dev/dri/renderD128), CONTAINER_PREFIX (default shots).
set -u
image=$1 sets=$(cd "$2" && pwd) editor=$(realpath "$3")
here=$(cd "$(dirname "$0")" && pwd)
scripts=$(cd "$here/../../../stereo-proof-rig/scripts" && pwd)
logs=$sets/../shots-logs homes=$sets/../shots-homes render=${RENDER:-/dev/dri/renderD128}
mkdir -p "$sets/shots" "$logs" "$homes"; logs=$(cd "$logs" && pwd); homes=$(cd "$homes" && pwd)
run() {
	kind=$1 w=$2 h=$3 n=${4:-1}
	home=$homes/shot-$kind-${w}x$h; rm -rf "$home"; mkdir -p "$home"
	start=$(date -u +%FT%TZ)
	timeout 150 docker run --rm --name "${CONTAINER_PREFIX:-shots}-$kind-${w}x$h" --pull=never --ulimit core=1 --network none --cap-add SYS_NICE \
		--cpus 4 --user "$(id -u):$(id -g)" --device "$render" --group-add "$(stat -c %g "$render")" \
		-e HOME=/home/u/case -e LANG=en_US.UTF-8 \
		--mount type=bind,src="$logs",dst=/out --mount type=bind,src="$home",dst=/home/u/case \
		--mount type=bind,src="$here",dst=/tools,readonly \
		--mount type=bind,src="$(dirname "$editor")",dst=/src,readonly \
		--mount type=bind,src="$scripts",dst=/scripts,readonly \
		--mount type=bind,src="$sets/flat",dst=/sets/flat,readonly \
		"$image" sh -c 'dbus-run-session -- sh /tools/shot.sh /out "$@"' sh "$kind" "$w" "$h" "$n" "$(basename "$editor")"
	status=$?
	printf '%s %s shot %s %sx%s outputs %s exit %s\n' "$start" "$(date -u +%FT%TZ)" "$kind" "$w" "$h" "$n" "$status" >> "$logs/rows-utc.txt"
	f=$logs/$kind-$((w * n))x$h.png
	[ -f "$f" ] && cp "$f" "$sets/shots/shot-$kind-$((w * n))x$h.png"
}
for size in 2560x1080 3440x1440 5120x1440; do
	w=${size%x*} h=${size#*x}
	for kind in ${KINDS:-desktop editor files terminal}; do
		run "$kind" "$w" "$h"
	done
done
[ "${TWODESK:-1}" = 1 ] && run twodesk 1920 1080 2
echo "SHOTS-DONE $(date -u +%FT%TZ)"
