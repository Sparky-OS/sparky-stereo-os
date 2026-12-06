#!/bin/bash
# SPDX-License-Identifier: MIT
# rows.sh OUTDIR (row 635, the first video wallpapers): every session row, one fresh login each, KWin on the NVIDIA card through CDI and the session's
# programs on llvmpipe (login-splash/run-case.sh CARD=nvidia), a virtual 1920x1080 output. Env: DOCKER_HOST, RENDER_GROUP,
# BASE_IMAGE (the published set, made by login-splash/mkrig.sh), GREEN_IMAGE (the same with the package installed by apt),
# GREEN_PW_IMAGE (GREEN_IMAGE plus pipewire, pipewire-bin and wireplumber, for the 2D output's own frame; flat-output-frame
# built beside this script by build-flat-output-frame.sh).
set -u
: "${BASE_IMAGE:?the published set}" "${GREEN_IMAGE:?the published set plus the package}" "${GREEN_PW_IMAGE:?the green image plus PipeWire}"
here=$(cd "$(dirname "$0")" && pwd)
out=${1:?outdir}
mkdir -p "$out"
W=file:///usr/share/wallpapers/stereo-wallpapers
row() {
	local name=$1 image=$2; shift 2
	local t0; t0=$(date -u +%FT%TZ)
	NAME_PREFIX=${NAME_PREFIX:-video-wallpaper-rig} CARD=nvidia bash "$here/../login-splash/run-case.sh" "$image" "$out/$name" W=1920 H=1080 \
		USER_SETUP=/rig-scripts/video-wallpaper/setup.sh DESKTOP_PROBE=/rig-scripts/video-wallpaper/probe.sh SETTLE=3 "$@" > "$out/$name.log" 2>&1
	echo "$name image=$image exit=$? started=$t0 ended=$(date -u +%FT%TZ) load=$(cut -d' ' -f1-3 /proc/loadavg)" >> "$out/rows.txt"
}
# red: the published set, the clip's path asked for anyway
row red-published-particles "$BASE_IMAGE" MODES=3d CLIP=$W/particles-sbs.mkv "SHOTS_AT=6"
# green: each clip at Background depth 10 (KWin's default, nothing saved) and 20, desktop, a window in front, lock screen
for clip in particles waves; do
	row $clip-3d-sunk-default "$GREEN_IMAGE" MODES=3d CLIP=$W/$clip-sbs.mkv LOCKCLIP=$W/$clip-sbs.mkv "SHOTS_AT=6 19" WINDOW=1 LOCK=1 LOCK_SHOTS=8
	row $clip-3d-sunk-20 "$GREEN_IMAGE" MODES=3d SUNK=20 CLIP=$W/$clip-sbs.mkv LOCKCLIP=$W/$clip-sbs.mkv "SHOTS_AT=6" WINDOW=1 LOCK=1 LOCK_SHOTS=8
	row $clip-2d "$GREEN_IMAGE" MODES=2d CLIP=$W/$clip-sbs.mkv LOCKCLIP=$W/$clip-sbs.mkv "SHOTS_AT=6" LOCK=1 LOCK_SHOTS=8
	# on a 2D output ScreenShot2 still answers the clip's two source views (stereo true, stereoOutput false): the output's own
	# picture is one frame of KWin's screencast of it, beside each capture (NAME-output.png)
	row $clip-2d-output "$GREEN_PW_IMAGE" MODES=2d PW=1 SCREENCAST=1 CLIP=$W/$clip-sbs.mkv LOCKCLIP=$W/$clip-sbs.mkv "SHOTS_AT=6" LOCK=1 LOCK_SHOTS=8
done
# the 2D control: the default desktop on a 2D screen, published set against published set plus the package
row control-2d-published "$BASE_IMAGE" MODES=2d "SHOTS_AT=6"
row control-2d-with-package "$GREEN_IMAGE" MODES=2d "SHOTS_AT=6"
echo done >> "$out/rows.txt"
