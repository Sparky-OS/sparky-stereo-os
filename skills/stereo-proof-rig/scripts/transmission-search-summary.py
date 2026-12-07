#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""transmission-search-summary.py ROW_DIR...: one JSON line per rig row of KRdp's automatic transmission search (row 1034,
continuation 16).

From the server's stamped lines (FH_RIG_TIMESTAMPS: seconds since boot) the search's windows (size sent, rate cap,
numbers, pictures encoded and shown, dropped, held), where it settled and when; from the receiver's takes
(receiver-frames.log: take, left number, right number, nanoseconds since boot, the same clock) the pictures taken a
second after the settle (from 1 s after it to the row's end) and before; the sizes the receiver says it got; the
calibration's line shown and hidden; check.py's rate, latency and load; ROW_DIR.load beside the row folder when the row script wrote the station's load there.
Continuation 19: `calibration` gives the calibration's seconds (from its "calibrating" line to the settle) and the pictures
the receiver took a second during it, whether the moving picture reached the phone while the search measured; the
drains before each new size and the windows that ended at once are in `events` and the window's `endedAtOnce`."""
import json, os, re, sys

stamp = re.compile(r'^\[\s*(\d+\.\d+)\]')
win = re.compile(r'Transmission search: (\d+)x(\d+) sent \(the stream is (\d+)x(\d+)\) at up to ([\d.]+) a second, numbers (\d): ([\d.]+) s, (\d+) encoded, (\d+) shown \(([\d.]+) a second\), (\d+) dropped: (held|not held)')
# KRdp +stereo3d22 (the steering): the window line's tail and the steering's own lines
steer_window = re.compile(r"; the steering's target ([\d.]+) Mbit/s, ceiling QP (\d+)(, the lead-in waited ([\d.]+) s for it)?(; ended at once[^;]*)?(; (a near miss, )?measured once more)?")
steer_second = re.compile(r'Rate steering second: (\d+) acknowledged, ([\d.]+) Mbit/s delivered, (-?[\d.]+) ms after writing \(the link\'s own (-?[\d.]+) ms\), ([\d.]+) Mbit/s encoded, target ([\d.]+) Mbit/s, held back ([\d.]+) %(, trying)?')
settle = re.compile(r'Transmission search: settled at (\d+)x(\d+) at up to ([\d.]+) a second \(numbers (\d), (held|NOT held by any size)\) after (\d+) windows in ([\d.]+) s; the desktop\'s picture (\d+)x(\d+) (.*)$')
for row in sys.argv[1:]:
    d = row.rstrip('/')
    out = {'row': os.path.basename(d), 'windows': [], 'settled': None, 'events': [], 'steering': [], 'steeringSeconds': []}
    calibrating_from = None
    first_stamp = None
    for line in open(os.path.join(d, 'server.log'), errors='replace'):
        m = stamp.match(line)
        t = float(m.group(1)) if m else None
        if t is not None and first_stamp is None:
            first_stamp = t
        if 'Rate steering: ' in line:
            out['steering'].append({'t': t, 'line': line.split('Rate steering: ', 1)[1].strip()[:240]})
            continue
        r = steer_second.search(line)
        if r:
            out['steeringSeconds'].append({'t': t, 'acked': int(r[1]), 'deliveredMbps': float(r[2]), 'ageMs': float(r[3]), 'baseMs': float(r[4]),
                                           'encodedMbps': float(r[5]), 'targetMbps': float(r[6]), 'heldBackPercent': float(r[7]), 'trying': bool(r[8])})
            continue
        if 'Transmission search' not in line and 'headset\'s screen' not in line and 'Display Settings' not in line:
            continue
        w = win.search(line)
        s = settle.search(line)
        if w:
            out['windows'].append({'t': t, 'size': f'{w[1]}x{w[2]}', 'stream': f'{w[3]}x{w[4]}', 'cap': float(w[5]), 'numbers': int(w[6]),
                                   'seconds': float(w[7]), 'encoded': int(w[8]), 'shown': int(w[9]), 'perSecond': float(w[10]),
                                   'dropped': int(w[11]), 'held': w[12] == 'held'})
            extra = steer_window.search(line)
            if extra:
                out['windows'][-1].update({'targetMbps': float(extra[1]), 'ceilingQp': int(extra[2]),
                                           'leadInWaited': float(extra[4]) if extra[4] else 0.0, 'endedAtOnce': bool(extra[5]), 'repeatNext': bool(extra[6])})
        elif s:
            out['settled'] = {'t': t, 'size': f'{s[1]}x{s[2]}', 'cap': float(s[3]), 'numbers': int(s[4]), 'held': s[5] == 'held',
                              'windows': int(s[6]), 'seconds': float(s[7]), 'desktop': f'{s[8]}x{s[9]}', 'desktopSent': s[10].startswith('is sent')}
        else:
            if 'Transmission search: calibrating' in line and t is not None:
                calibrating_from = t
            out['events'].append({'t': t, 'line': line.split('org.kde.krdp: ', 1)[-1].strip()[:200]})
    takes = []
    for line in open(os.path.join(d, 'receiver-frames.log')):
        p = line.split()
        if len(p) >= 4:
            takes.append(int(p[3]) / 1e9)
    if takes:
        end = takes[-1]
        out['takenPerSecondAll'] = round(len(takes) / max(0.001, end - takes[0]), 1)
        if out['settled']:
            t0 = out['settled']['t'] + 1
            after = [x for x in takes if x >= t0]
            out['afterSettle'] = {'seconds': round(end - t0, 1), 'takenPerSecond': round(len(after) / max(0.001, end - t0), 1) if after else 0}
            if calibrating_from is not None:
                during = [x for x in takes if calibrating_from <= x < out['settled']['t']]
                span = max(0.001, out['settled']['t'] - calibrating_from)
                out['calibration'] = {'seconds': round(span, 1), 'takenPerSecondDuring': round(len(during) / span, 1)}
    sizes = []
    fh = os.path.join(d, 'flat-headset.log')
    if os.path.exists(fh):
        for line in open(fh, errors='replace'):
            m = re.search(r'the picture is (\d+x\d+) from frame (\d+)', line)
            if m:
                sizes.append([m[1], int(m[2])])
    out['receiverSizes'] = sizes
    try:
        c = json.load(open(os.path.join(d, 'check.json')))
        out['check'] = {k: c.get(k) for k in ('passed', 'takenPerSecond', 'paintedPerSecond', 'h264Fallback', 'liveHevc', 'encoders', 'krdpLateDropped', 'latencyMs', 'cpuSeconds', 'stationLoad', 'codecFailure')}
    except Exception as e:
        out['check'] = {'error': str(e)}
    lf = d + '.load'
    out['load'] = open(lf).read().split('\n')[:2] if os.path.exists(lf) else None
    if os.path.exists(os.path.join(d, 'link.log')) and os.path.exists(os.path.join(d, 'settings')):
        out['settings'] = open(os.path.join(d, 'settings')).read().strip()
    print(json.dumps(out))
