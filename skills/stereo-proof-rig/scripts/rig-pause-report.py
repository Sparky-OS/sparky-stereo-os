#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""rig-pause-report.py OFFSET_NS ROW_FOLDER...: who stopped in each hole of the rig picture's painting (trap 14).

OFFSET_NS: CLOCK_REALTIME minus CLOCK_MONOTONIC on the station (the same kernel clock inside the containers).
Per row folder (a headset rig row with FH_RIG_CLOCK=1 and FH_RIG_KWIN_PERF=1, the host's clock moved in): picture-frames.log ("NUMBER MONOTONIC_NS" per painted frame), clock.log (the
second clock in the row's container, "MONOTONIC_NS" every 10 ms), host-clock.log (the same on the host),
"kwin perf statistics Virtual-is762i-panel.csv" (KWin: one line per presented frame of the panel's output, monotonic ns)
and picture.log (the picture's WAYLAND_DEBUG trace, "[HH:MM:SS.uuuuuu]" UTC time of day, with Qt's Wayland log lines
between them in order).
A hole is a gap of more than HOLE_MS (default 200) between two painted frames. For each hole: the longest gap of each
clock that overlaps it, KWin's presented frames inside it and its longest gap between presented frames, and from the
trace the picture's commits, frame requests and frame callbacks (wl_callback.done) inside it, the last of each before
it and the Qt lines inside it. Also, over the whole row, how long KWin took from a commit to its frame callback and the
picture from a callback to its next commit (median, 99th percentile, max), so a hole can be set against the usual.
Prints one JSON object per hole, then one per row with the row's distributions."""
import bisect, datetime, glob, json, os, re, statistics, sys

offset = int(sys.argv[1])
HOLE = float(os.environ.get('HOLE_MS', '200')) * 1e6
trace_re = re.compile(r'^\[(\d\d):(\d\d):(\d\d)\.(\d{6})\] (\{[^}]*\})?\s*(->)?\s*(\S+)')


def times(path, col=0, sep=None, skip=0):
    if not os.path.exists(path):
        return []
    out = []
    with open(path) as f:
        for i, l in enumerate(f):
            if i < skip:
                continue
            p = l.strip().split(sep)
            try:
                out.append(int(p[col]))
            except (ValueError, IndexError):
                pass
    return sorted(out)


def longest_overlapping_gap(ts, a, b):
    """Longest gap between consecutive stamps that overlaps [a, b] (ms), with its start and end."""
    if len(ts) < 2:
        return None
    i = max(bisect.bisect_left(ts, a) - 1, 0)
    best = (0, None, None)
    while i + 1 < len(ts) and ts[i] <= b:
        g = ts[i + 1] - ts[i]
        if g > best[0]:
            best = (g, ts[i], ts[i + 1])
        i += 1
    return {'ms': round(best[0] / 1e6, 1), 'fromMsAfterHoleStart': round((best[1] - a) / 1e6, 1) if best[1] else None}


def pct(xs, q):
    if not xs:
        return None
    xs = sorted(xs)
    return round(xs[min(len(xs) - 1, int(q * len(xs)))] / 1e6, 2)


for row in sys.argv[2:]:
    name = os.path.basename(row.rstrip('/'))
    day = open(os.path.join(row, 'started')).read().strip()[:10] if os.path.exists(os.path.join(row, 'started')) else None
    paint = times(os.path.join(row, 'picture-frames.log'), col=1)
    clock = times(os.path.join(row, 'clock.log'))
    host = times(os.path.join(row, 'host-clock.log'))
    perf = glob.glob(os.path.join(row, 'kwin perf statistics Virtual-is762i-panel.csv'))
    flips = times(perf[0], col=1, sep=',', skip=1) if perf else []
    renders = times(perf[0], col=2, sep=',', skip=1) if perf else []
    # The trace: (monotonic ns, kind, text). Qt lines without a time get the time of the trace line before them.
    trace = []
    last = None
    pending = set()  # wl_callback ids made by wl_surface.frame and not answered yet (Mesa's sync callbacks are not frames)
    base = datetime.datetime.fromisoformat(day + 'T00:00:00+00:00').timestamp() if day else None
    if base is not None and os.path.exists(os.path.join(row, 'picture.log')):
        for l in open(os.path.join(row, 'picture.log'), errors='replace'):
            m = trace_re.match(l)
            if m:
                h, mi, s, us = map(int, m.group(1, 2, 3, 4))
                real = int((base + h * 3600 + mi * 60 + s) * 1e9) + us * 1000
                last = real - offset
                msg = m.group(7)
                if m.group(6):
                    kind = 'commit' if msg.endswith('.commit()') else 'frame' if re.search(r'wl_surface#\d+\.frame\(', msg) else 'request'
                    if kind == 'frame':
                        cb = re.search(r'new id wl_callback#(\d+)', l)
                        if cb:
                            pending.add(cb.group(1))
                else:
                    cb = re.match(r'wl_callback#(\d+)\.done\(', msg)
                    kind = 'done' if cb and cb.group(1) in pending else 'event'
                    if kind == 'done':
                        pending.discard(cb.group(1))
                trace.append((last, kind, l.strip()[:160]))
            elif last is not None and l.startswith('qt.'):
                trace.append((last, 'qt', l.strip()[:160]))
    commits = [t for t, k, _ in trace if k == 'commit']
    dones = [t for t, k, _ in trace if k == 'done']
    # Usual times: a commit to the next frame callback (KWin's side), a frame callback to the next commit (the picture's).
    to_done, to_commit = [], []
    for c in commits:
        j = bisect.bisect_right(dones, c)
        if j < len(dones):
            to_done.append(dones[j] - c)
    for d in dones:
        j = bisect.bisect_right(commits, d)
        if j < len(commits):
            to_commit.append(commits[j] - d)
    holes = 0
    for a, b in zip(paint, paint[1:]):
        if b - a <= HOLE:
            continue
        holes += 1
        utc = lambda ns: datetime.datetime.fromtimestamp((ns + offset) / 1e9, datetime.timezone.utc).strftime('%H:%M:%S.%f')[:-3] + 'Z'
        inside = [(t, k, x) for t, k, x in trace if a < t < b]
        before = [(t, k, x) for t, k, x in trace if t <= a]
        lastof = lambda kind: next(((round((t - a) / 1e6, 1), x) for t, k, x in reversed(before) if k == kind), None)
        firstafter = lambda kind: next(((round((t - a) / 1e6, 1), x) for t, k, x in trace if t >= b and k == kind), None)
        rep = {
            'row': name, 'holeStartUtc': utc(a), 'holeMs': round((b - a) / 1e6, 1),
            'containerClockGap': longest_overlapping_gap(clock, a, b),
            'hostClockGap': longest_overlapping_gap(host, a, b),
            'kwinPresentedInHole': sum(1 for t in flips if a < t < b),
            'kwinRenderStartsInHole': sum(1 for t in renders if a < t < b),
            'kwinLongestPresentGap': longest_overlapping_gap(flips, a, b),
            'trace': {
                'commitsInHole': sum(1 for _, k, _ in inside if k == 'commit'),
                'frameRequestsInHole': sum(1 for _, k, _ in inside if k == 'frame'),
                'framecallbacksInHole': [(round((t - a) / 1e6, 1), x) for t, k, x in inside if k == 'done'][:6],
                'qtLinesInHole': [(round((t - a) / 1e6, 1), x) for t, k, x in inside if k == 'qt'][:8],
                'otherInHole': [(round((t - a) / 1e6, 1), x) for t, k, x in inside if k in ('request', 'event')][:8],
                'lastCommitBefore': lastof('commit'), 'lastFrameRequestBefore': lastof('frame'), 'lastDoneBefore': lastof('done'),
                'firstDoneAfter': firstafter('done'), 'firstCommitAfter': firstafter('commit'),
            },
        }
        print(json.dumps(rep))
    print(json.dumps({'row': name, 'painted': len(paint), 'holes': holes,
                      'containerClock': {'stamps': len(clock), 'longestGapMs': round(max((y - x for x, y in zip(clock, clock[1:])), default=0) / 1e6, 1)},
                      'hostClock': {'stamps': len(host), 'longestGapMs': round(max((y - x for x, y in zip(host, host[1:])), default=0) / 1e6, 1)},
                      'kwinPresented': len(flips),
                      'kwinLongestPresentGapMs': round(max((y - x for x, y in zip(flips, flips[1:])), default=0) / 1e6, 1),
                      'commitToDoneMs': {'p50': pct(to_done, .5), 'p99': pct(to_done, .99), 'max': pct(to_done, 1)},
                      'doneToCommitMs': {'p50': pct(to_commit, .5), 'p99': pct(to_commit, .99), 'max': pct(to_commit, 1)}}))
