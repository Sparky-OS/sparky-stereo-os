#!/bin/bash
# Row 682, continuation 10 (diagnosis): rows/quickrestart.sh under PipeWire's debug log in files (rows/stalllog.sh), the FFmpeg
# converter's own log included, for what the engine offered the second program after a first one that named its own mode.
STALL_ROW=quickrestart STALL_DEBUG=pw.link:4,pw.node:4,spa.videoadapter:4,spa.v4l2:4,spa.videoconvert.ffmpeg:4 \
	exec bash /kit/uvc-gadget-guest/rows/stalllog.sh
