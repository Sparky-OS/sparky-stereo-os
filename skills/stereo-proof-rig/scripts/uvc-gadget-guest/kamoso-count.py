#!/usr/bin/env python3
"""Row 682, continuation 11: one line per Kamoso run of the rig's kamosorepeat row, from a boot's run folder.

usage: kamoso-count.py RUN [RUN...]
For each run: the boot, its place in the boot, the camera state, how often Kamoso toggled its recording action and whether its
QML overflowed (the loop), the photo and video rows, how often Kamoso was started and how often it ended with a segmentation
fault (the shell's line in its log), and from GStreamer's pipewiresrc log
(kamoso-STATE-gst-N.log.gz, when the boot kept it) the longest wait from a stream's connect to its streaming state and any
"error starting stream" with its reason. A loop is a run with more than 100 toggles or any stack overflow line.
"""
import gzip
import re
import sys
from pathlib import Path

TS = re.compile(r'^(\d+):(\d\d):(\d\d\.\d+)\s')


def gst_waits(path):
    """(longest connect-to-streaming wait in s, reasons of failed starts, number of connects)."""
    if not path.exists():
        return None, [], 0
    longest, reasons, connects, pending = 0.0, [], 0, None
    with gzip.open(path, 'rt', errors='replace') as f:
        for line in f:
            if 'pipewiresrc' not in line:
                continue
            m = TS.match(line)
            if not m:
                continue
            t = int(m.group(1)) * 3600 + int(m.group(2)) * 60 + float(m.group(3))
            if 'connect capture with path' in line:
                connects += 1
                pending = t
            elif 'got stream state streaming' in line and pending is not None:
                longest = max(longest, t - pending)
                pending = None
            elif 'error starting stream:' in line:
                reasons.append(line.rsplit('error starting stream:', 1)[1].strip())
            elif 'error during negotiation' in line:
                # wait_negotiated() gave up: the connect it waited for never negotiated (30 s, pipewiresrc's timeout)
                wait = t - pending if pending is not None else 0.0
                longest = max(longest, wait)
                reasons.append(f'negotiation failed after {wait:.1f} s')
                pending = None
    return longest, reasons, connects


def runs(folder):
    folder = Path(folder)
    src = folder / 'kamosorepeat.txt'
    if not src.exists() or src.stat().st_size == 0:
        src = folder / 'cmd' / 'kamosorepeat.out'  # a boot still running: the row's output so far
    text = src.read_text(errors='replace') if src.exists() else ''
    blocks = re.split(r'^(?=== run \d+, state )', text, flags=re.M)
    for b in blocks:
        m = re.match(r'== run (\d+), state (\w+), ([\d:.]+); runs of this row before it in this boot: (\d+); the kamoso row ran before: (\w+)', b)
        if not m:
            continue
        n, state, start, before, krow = m.group(1), m.group(2), m.group(3), int(m.group(4)), m.group(5)
        photo = re.search(r'kamoso-\w+-photo: photo \[([^\]]*)\]', b)
        video = re.search(r'kamoso-\w+-video: video \[([^\]]*)\]', b)
        s = re.search(r'kamosorepeat run \d+ \(\w+\): Kamoso toggled its recording action (\S+) times; (\S+) stack overflow lines; Kamoso started (\S+)', b)
        toggles = int(s.group(1)) if s and s.group(1).isdigit() else None
        overflow = int(s.group(2)) if s and s.group(2).isdigit() else None
        loop = toggles is not None and (toggles > 100 or (overflow or 0) > 0)
        longest, reasons, connects = gst_waits(folder / f'kamoso-{state}-gst-{n}.log.gz')
        log = folder / f'kamoso-{state}-log-{n}.txt'
        crashes = log.read_text(errors='replace').count('Segmentation fault') if log.exists() else None
        first = 'first' if before == 0 and krow == 'no' else ('after kamoso row' if krow == 'yes' and before == 0 else f'after {before + (3 if krow == "yes" else 0)}')
        yield {
            'boot': folder.name, 'run': int(n), 'state': state, 'start': start, 'place': first,
            'toggles': toggles, 'overflow': overflow, 'loop': loop,
            'photo': 'taken' if photo and photo.group(1) else 'none', 'video': 'taken' if video and video.group(1) else 'none',
            'starts': s.group(3) if s else '?', 'gst_longest': longest, 'gst_fail': reasons, 'connects': connects,
            'crashes': crashes,
        }


def main():
    print('boot | run | state | UTC start | place | toggles | overflow | loop | photo | video | Kamoso starts | crashes | longest connect-to-streaming (s) | failed starts')
    for folder in sys.argv[1:]:
        for r in runs(folder):
            g = '-' if r['gst_longest'] is None else f"{r['gst_longest']:.2f}"
            print(f"{r['boot']} | {r['run']} | {r['state']} | {r['start']} | {r['place']} | {r['toggles']} | {r['overflow']} | "
                  f"{'LOOP' if r['loop'] else 'no'} | {r['photo']} | {r['video']} | {r['starts']} | {r['crashes']} | {g} | {'; '.join(r['gst_fail']) or '-'}")


if __name__ == '__main__':
    main()
