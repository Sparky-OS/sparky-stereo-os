#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# rig-mode-change-report.py ROW_FOLDER [MAX_GAP_MS]: did the picture follow a size change during a row (row 1034, trap 16)?
# Prints one JSON object; exit 0 when the picture followed, 1 when it did not.
# FH_RIG_EXPECT_SIZE=WxH (row 1034, continuation 7): the stream keeps the size its consumer asked for (KWin fits the
# output's picture into it); exit 0 only when every picture the receiver and the encoder saw had that size, with the
# same gap limit, the same eye matching and frames after the last step.
#
# The encoder's side, by card:
#   VA-API: FFmpeg's trace gives every input frame ("Input frame: WxH (PTS)", PTS in milliseconds): sizes and input gaps.
#   NVENC:  hevc_nvenc writes no per-frame trace. The sizes come from KPipeWire's rebuild lines ("Source size changed
#           from QSize(..) to QSize(W, H)"), the first size from KRdp's "live HEVC Main QSize(W, H)", and, with KRdp
#           +stereo3d17, from its "Headset video: frame N is QSize(W, H)" lines. With FH_RIG_TIMESTAMPS=1 (Qt messages carry
#           the time since boot) each rebuild is timed to KRdp's first frame of the new size (rebuildToFirstFrameMs).
# The receiver's side, either card: receiver-frames.log (count, left eye's frame number, right eye's, monotonic ns), and
# the sizes the receiver logs ("the picture is WxH", "the decoder's picture is WxH": the iPhone session code of
# flat-headset order1034 and newer; an older receiver logs none and ends the row on a new size).
# The picture followed when more than one size reached the receiver (or, for a receiver that logs no size, the encoder
# took more than one), no receiver gap and no VA-API input gap exceeded MAX_GAP_MS (default 250) after the first
# frame, the receiver went on for at least 60 pictures after two seconds past the script's last step, and the pictures
# during the change show one frame number in both eyes, a new number in at least 90 % of them (a squeezed or stale
# picture repeats one).
import json
import os
import re
import sys

row = sys.argv[1]
limit = float(sys.argv[2]) if len(sys.argv) > 2 else 250.0


def text(name):
    path = os.path.join(row, name)
    return open(path, errors='replace').read() if os.path.exists(path) else ''


def qsize(m):
    return m.group(1) + 'x' + m.group(2)


server = text('server.log')
frames, rebuilds, rebuildTimes, sentSizes = [], [], [], []
stamp = re.compile(r'^\[\s*(\d+\.\d+)\]')
for line in server.splitlines():
    if m := re.search(r'Input frame: (\d+)x(\d+) \((-?\d+)\)', line):
        frames.append((m.group(1) + 'x' + m.group(2), int(m.group(3))))
    elif 'Source size changed' in line:
        rebuilds.append(line.strip()[:200])
        to = re.search(r'to QSize\((\d+), (\d+)\)', line)
        t = stamp.search(line)
        rebuildTimes.append((float(t.group(1)) if t else None, qsize(to) if to else ''))
    elif m := re.search(r'Headset video: frame (\d+) is QSize\((\d+), (\d+)\)', line):
        t = stamp.search(line)
        sentSizes.append((float(t.group(1)) if t else None, int(m.group(1)), m.group(2) + 'x' + m.group(3)))
encoder = 'vaapi' if frames else ('nvenc' if 'hevc_nvenc' in server or 'h264_nvenc' in server else 'unknown')
sizes, runs = {}, []
for size, pts in frames:
    sizes[size] = sizes.get(size, 0) + 1
    if not runs or runs[-1][0] != size:
        runs.append([size, pts, pts, 0])
    runs[-1][2] = pts
    runs[-1][3] += 1
gaps = [[frames[i - 1][1], frames[i][1] - frames[i - 1][1]] for i in range(1, len(frames)) if frames[i][1] - frames[i - 1][1] > 100]
encoderSizes = list(sizes)
if encoder != 'vaapi':
    first = re.search(r'live HEVC Main QSize\((\d+), (\d+)\)', server)
    encoderSizes = ([qsize(first)] if first else []) + [s for _, s in rebuildTimes if s]
# Each timed rebuild to the first frame KRdp sent at that size.
rebuildToFirst = []
for t, size in rebuildTimes:
    sent = [s for s in sentSizes if t is not None and s[0] is not None and s[0] >= t and s[2] == size]
    if sent:
        rebuildToFirst.append({'size': size, 'ms': round((sent[0][0] - t) * 1000, 1), 'frame': sent[0][1]})
received = []
for line in text('receiver-frames.log').splitlines():
    parts = line.split()
    if len(parts) == 4:
        received.append((int(parts[1]), int(parts[2]), int(parts[3])))
receiverGaps = [[round(received[i - 1][2] / 1e9, 3), round((received[i][2] - received[i - 1][2]) / 1e6, 1)]
                for i in range(1, len(received)) if received[i][2] - received[i - 1][2] > 100e6]
receiverLog = text('flat-headset.log')
receiverSizes = []
for m in re.finditer(r"HEVC Main (\d+)x(\d+) at|the picture is (\d+)x(\d+) from frame|the decoder's picture is (\d+)x(\d+) from frame", receiverLog):
    w, h = next((m.group(i), m.group(i + 1)) for i in (1, 3, 5) if m.group(i))
    if not receiverSizes or receiverSizes[-1] != w + 'x' + h:
        receiverSizes.append(w + 'x' + h)
# H.264 (no HEVC size lines): the app's desktop is the panel it connected with, and any desktop size it refused.
if not receiverSizes:
    appLog = text('flat-headset.log')
    for m in re.finditer(r'desktop connection starting for a panel of (\d+)x(\d+)|desktop of (\d+)x(\d+) (?:refused|fitted)', appLog):
        w, h = (m.group(1), m.group(2)) if m.group(1) else (m.group(3), m.group(4))
        if not receiverSizes or receiverSizes[-1] != w + 'x' + h:
            receiverSizes.append(w + 'x' + h)
steps, stepTimes = [], []
for line in text('at.log').splitlines():
    steps.append(line.strip())
    if m := re.search(r'uptime=(\d+\.\d+)', line):
        stepTimes.append(float(m.group(1)))
# The pictures from the first step to two seconds after the last: one number in both eyes, and new numbers.
during = [r for r in received if stepTimes and stepTimes[0] * 1e9 <= r[2] <= (stepTimes[-1] + 2) * 1e9]
matched = [r for r in during if r[0] == r[1] and r[0] >= 0]
distinct = len({r[0] for r in matched})
after = [r for r in received if stepTimes and r[2] > (stepTimes[-1] + 2) * 1e9]
result = {'row': row.rstrip('/').split('/')[-1], 'encoder': encoder, 'encoderInputFrames': len(frames), 'sizes': sizes,
          'encoderSizes': encoderSizes, 'sizeRuns': [{'size': r[0], 'firstPtsMs': r[1], 'lastPtsMs': r[2], 'frames': r[3]} for r in runs],
          'gapsOver100msInEncoderInputPtsMs': gaps, 'rebuildToFirstFrameMs': rebuildToFirst, 'receiverSizes': receiverSizes,
          'receiverFrames': len(received), 'receiverGapsOver100msMs': receiverGaps, 'receiverMaxGapMs': max([g[1] for g in receiverGaps], default=0),
          'picturesDuringChange': len(during), 'bothEyesOneNumber': len(matched), 'distinctNumbers': distinct,
          'receiverFramesAfterLastStep': len(after), 'kpipewireRebuildLines': rebuilds, 'scriptSteps': steps}
print(json.dumps(result))
reached = len(receiverSizes) > 1 if receiverSizes else len(set(encoderSizes)) > 1
eyes = bool(during) and len(matched) >= 0.95 * len(during) and distinct >= 0.9 * len(during)
followed = (reached and not any(g[1] > limit for g in gaps) and not any(g[1] > limit for g in receiverGaps)
            and len(after) >= 60 and eyes)
expectSize = os.environ.get('FH_RIG_EXPECT_SIZE', '')
if expectSize:
    kept = (bool(receiverSizes) and set(receiverSizes) == {expectSize} and set(encoderSizes) <= {expectSize}
            and not any(g[1] > limit for g in gaps) and not any(g[1] > limit for g in receiverGaps) and len(after) >= 60 and eyes)
    sys.exit(0 if kept else 1)
sys.exit(0 if followed else 1)
