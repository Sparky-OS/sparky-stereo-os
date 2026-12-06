#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# rig-mode-change-report.py ROW_FOLDER [MAX_GAP_MS]: did the picture follow a size change during a row (row 1034, trap 16)?
# Reads the encoder's "Input frame: WxH (PTS)" lines in server.log (FFmpeg's VA-API trace, PTS in milliseconds), the
# receiver's frames (receiver-frames.log: count, id, id, monotonic ns), KPipeWire's "Source size changed" lines, and the
# script's steps (at.log). Prints one JSON object. Exit 0 when the encoder took frames of more than one size and neither
# the encoder's input nor the receiver had a gap over MAX_GAP_MS (default 250) after the first frame; 1 otherwise.
import json
import re
import sys

row = sys.argv[1]
limit = float(sys.argv[2]) if len(sys.argv) > 2 else 250.0
frames, rebuilds = [], []
for line in open(row + '/server.log', errors='replace'):
    if m := re.search(r'Input frame: (\d+)x(\d+) \((-?\d+)\)', line):
        frames.append((m.group(1) + 'x' + m.group(2), int(m.group(3))))
    elif 'Source size changed' in line:
        rebuilds.append(line.strip()[:200])
sizes, runs = {}, []
for size, pts in frames:
    sizes[size] = sizes.get(size, 0) + 1
    if not runs or runs[-1][0] != size:
        runs.append([size, pts, pts, 0])
    runs[-1][2] = pts
    runs[-1][3] += 1
gaps = [[frames[i - 1][1], frames[i][1] - frames[i - 1][1]] for i in range(1, len(frames)) if frames[i][1] - frames[i - 1][1] > 100]
received = []
for line in open(row + '/receiver-frames.log', errors='replace'):
    parts = line.split()
    if len(parts) == 4:
        received.append(int(parts[3]))
receiverGaps = [round((received[i] - received[i - 1]) / 1e6, 1) for i in range(1, len(received)) if received[i] - received[i - 1] > 100e6]
steps = [line.strip() for line in open(row + '/at.log')] if __import__('os').path.exists(row + '/at.log') else []
result = {'row': row.rstrip('/').split('/')[-1], 'encoderInputFrames': len(frames), 'sizes': sizes,
          'sizeRuns': [{'size': r[0], 'firstPtsMs': r[1], 'lastPtsMs': r[2], 'frames': r[3]} for r in runs],
          'gapsOver100msInEncoderInputPtsMs': gaps, 'receiverFrames': len(received), 'receiverGapsOver100msMs': receiverGaps,
          'kpipewireRebuildLines': rebuilds, 'scriptSteps': steps}
print(json.dumps(result))
followed = len(sizes) > 1 and not any(g[1] > limit for g in gaps) and not any(g > limit for g in receiverGaps)
sys.exit(0 if followed else 1)
