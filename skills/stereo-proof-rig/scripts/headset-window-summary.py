#!/usr/bin/env python3
"""headset-window-summary.py ROW CARD KRDP LINK UTC LOAD RC: one JSON line: the receiver's rate and check (check.json), KRdp's late
drops and last counters, and its once-a-second "Headset video window" lines (median of the per-second average acknowledgement
age, the largest single acknowledgement age, the oldest unacknowledged frame's largest age, frames in flight, the allowance),
the relay's delivered rate when there is one. The first two seconds (the encoder's start) are left out of the window lines."""
import json, os, re, statistics, sys
row, card, krdp, link, utc, load, rc = sys.argv[1:8]
c = json.load(open(os.path.join(row, 'check.json')))
pat = re.compile(r'Headset video window: sent (\d+) in ([\d.]+) ms, acknowledged (\d+) after ([\d.]+) ms on average \(at most ([\d.]+)\), '
                 r'oldest unacknowledged at most ([\d.]+) ms, at most (\d+) in flight, allowance (\d+)')
lines = []
try:
    for line in open(os.path.join(row, 'server.log'), errors='replace'):
        m = pat.search(line)
        if m:
            lines.append([float(x) for x in m.groups()])
except FileNotFoundError:
    pass
lines = lines[2:]
win = None
if lines:
    col = lambda i: [l[i] for l in lines]
    win = {'seconds': len(lines), 'sentPerSecond': round(statistics.median([l[0] * 1000 / l[1] for l in lines]), 1),
           'ackMsMedian': round(statistics.median(col(3)), 1), 'ackMsMax': max(col(4)), 'oldestMsMax': max(col(5)),
           'oldestMsMedian': round(statistics.median(col(5)), 1), 'inFlightMax': int(max(col(6))), 'allowance': sorted(set(int(x) for x in col(7)))}
relay = None
lp = os.path.join(row, 'link.log')
if os.path.exists(lp):
    rates, queued = [], []
    for line in open(lp, errors='replace'):
        m = re.match(r'\s*([\d.]+) to-receiver delivered \d+ rate ([\d.]+) Mbit/s queued (\d+)', line)
        if m and float(m.group(1)) > 3 and float(m.group(2)) > 0:
            rates.append(float(m.group(2))); queued.append(int(m.group(3)))
    if rates:
        relay = {'toReceiverMbpsMedian': round(statistics.median(rates), 2), 'queuedBytesMax': max(queued)}
print(json.dumps({'row': os.path.basename(row), 'card': card, 'krdp': krdp, 'link': link, 'utc': utc, 'loadAtStart': float(load), 'rowExit': int(rc),
                  'checkPassed': c.get('passed'), 'takenPerSecond': c.get('takenPerSecond'), 'paintedPerSecond': c.get('paintedPerSecond'),
                  'krdpLateDropped': c.get('krdpLateDropped'), 'headsetCounters': c.get('headsetCounters'), 'h264Fallback': c.get('h264Fallback'),
                  'encodedMbps': c.get('encodedMbps'), 'latencyMs': c.get('latencyMs'), 'cpuSeconds': c.get('cpuSeconds'), 'window': win, 'relay': relay}))
