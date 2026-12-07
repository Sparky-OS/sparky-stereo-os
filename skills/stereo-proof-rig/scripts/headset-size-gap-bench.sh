#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# headset-size-gap-bench.sh CARD PART CONTENT (row 1034, continuation 19): inside a container with the card (amd: VA-API on renderD128; nvidia: NVENC). Off the rig, the bits the line costs:
#  part "size": the content panning P pixels a frame (P = 1, 3, 4: whole desktop pixels, as a desktop moves) at 1920x1080,
#   shrunk with area integration (swscale's area, as KWin shrinks) to each size, encoded at 60 a second under a low VBR
#   target with the line as qmax (HEVC 23), so the line binds every picture: KB a picture at each size and pan.
#  part "gap": the same at 960x540 and 1440x810 with only every G-th frame encoded (G = 1, 2, 4, 8): what a held-back
#   stretch costs a picture (trap 55).
set -uo pipefail
card=$1 part=$2 content=${3:-photo}
if [ "$card" = amd ]; then
  enc=(-init_hw_device vaapi=va:/dev/dri/renderD128 -filter_hw_device va); up=",format=nv12,hwupload"; codec=(-c:v hevc_vaapi -rc_mode VBR -async_depth 1)
else
  enc=(); up=",format=nv12"; codec=(-c:v hevc_nvenc -preset p1 -tune ull -rc vbr -qmin 1)
fi
one() { # SIZE PAN GAP
  local s=$1 p=$2 g=$3 w=${1%x*} h=${1#*x}
  local sel=""; [ "$g" -gt 1 ] && sel=",select=not(mod(n\\,$g)),setpts=N/(60/$g)/TB"
  ffmpeg -hide_banner -loglevel error -y "${enc[@]}" -loop 1 -framerate 60 -t 12 -i /w/content/$content.png \
    -vf "format=bgr0,scroll=horizontal=$p/1920,scale=$w:$h:flags=area$sel$up" -frames:v $(( (120 / g) > 6 ? (120 / g) : 6 )) \
    "${codec[@]}" -b:v 1000000 -maxrate 1000000 -bufsize 200000 -bf 0 -g 1800 -qmax 23 -r $((60 / g)) /bench/o.mkv || { echo "$s pan $p gap $g FAILED"; return; }
  ffprobe -v error -select_streams v -show_entries packet=size,flags -of csv=p=0 /bench/o.mkv | python3 -I -c '
import sys
rows=[l.strip().split(",") for l in sys.stdin if l.strip()]
p=[int(r[0]) for r in rows[1:] if "K" not in r[1]]
s, pan, g = sys.argv[1:4]
key=int(rows[0][0])
print(f"{sys.argv[4]} {s} pan {pan} gap {g}: key {key/1000:.0f} KB, P median {sorted(p)[len(p)//2]/1000:.1f} KB, {sum(p)*8*60/int(g)/len(p)/1e6:.2f} Mbit/s at {60//int(g)} a second")' "$s" "$p" "$g" "$card"
}
if [ "$part" = size ]; then
  for p in 1 3 4; do for s in 1920x1080 1440x810 1280x720 960x540 640x360 480x270; do one $s $p 1; done; done
else
  for s in 960x540 1440x810; do for g in ${GAPS:-1 2 4 8}; do one $s 4 $g; done; done
fi
