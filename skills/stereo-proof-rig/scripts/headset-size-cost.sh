#!/bin/bash
# headset-size-cost.sh PICTURE.png OUT_DIR [RENDER_NODE] [QP]: the bits each transmission size needs at the line, off the rig.
# The picture (1920x1080) pans 4 pixels a frame at 60 a second (FFmpeg's scroll filter), is shrunk on the card to each size
# the search tries, and is encoded by hevc_vaapi with the line as its quantiser ceiling under a low VBR target, so the
# ceiling binds every picture. Prints KB a picture and Mbit/s at 60 per size. Run it in a container with the render node.
set -euo pipefail
picture=$1 out=$2 node=${3:-/dev/dri/renderD128} qp=${4:-23}
mkdir -p "$out"
for s in 1920x1080 1440x810 1280x720 960x540 640x360; do
  w=${s%x*} h=${s#*x}
  ffmpeg -hide_banner -loglevel error -y -init_hw_device "vaapi=va:$node" -filter_hw_device va -loop 1 -framerate 60 -i "$picture" \
    -vf "format=bgr0,scroll=horizontal=4/1920,hwupload,scale_vaapi=w=$w:h=$h:format=nv12:out_range=full:out_color_matrix=bt709" -frames:v 180 \
    -c:v hevc_vaapi -rc_mode VBR -b:v 1000000 -maxrate 1000000 -bufsize 200000 -bf 0 -g 1800 -async_depth 1 -qmax "$qp" -r 60 "$out/size-$s.mkv"
  bytes=$(stat -c %s "$out/size-$s.mkv")
  python3 -I -c 'import sys; b, s = int(sys.argv[1]), sys.argv[2]; print(f"{s} {b / 180 / 1000:.1f} KB a picture, {b * 8 / 3 / 1e6:.2f} Mbit/s at 60")' "$bytes" "$s"
done
