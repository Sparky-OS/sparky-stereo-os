#!/bin/sh
# SPDX-License-Identifier: MIT
# make-film.sh OUT_DIR: the marked 3D test film of row 819, made with the rig image's FFmpeg.
# Two 960x540 eyes side by side, left first: left red with a white square at x 470..569, right blue with the square at
# x 350..449 (both y 220..319), 40 s at 24 frames a second, a 440 Hz tone, H.264 with the frame packing SEI
# (side by side, x264 frame-packing=3) in Matroska with StereoMode 1 (side by side, left eye first).
set -eu
OUT=${1:?}
ffmpeg -hide_banner -loglevel error -y \
	-f lavfi -i "color=c=0xDC1E1E:s=960x540:r=24:d=40,drawbox=x=470:y=220:w=100:h=100:color=white:t=fill" \
	-f lavfi -i "color=c=0x1E1EDC:s=960x540:r=24:d=40,drawbox=x=350:y=220:w=100:h=100:color=white:t=fill" \
	-f lavfi -i "sine=frequency=440:sample_rate=48000:duration=40" \
	-filter_complex "[0:v][1:v]hstack=inputs=2,format=yuv420p[v]" -map "[v]" -map 2:a \
	-c:v libx264 -preset veryfast -crf 12 -x264-params frame-packing=3 -c:a aac -b:a 128k \
	-metadata:s:v:0 stereo_mode=left_right "$OUT/lr-marked.mkv"
ffprobe -hide_banner -v error -show_entries stream=codec_name,width,height,sample_aspect_ratio:stream_side_data:stream_tags \
	-of json "$OUT/lr-marked.mkv" > "$OUT/lr-marked.ffprobe.json"
sha256sum "$OUT/lr-marked.mkv" > "$OUT/lr-marked.sha256"
