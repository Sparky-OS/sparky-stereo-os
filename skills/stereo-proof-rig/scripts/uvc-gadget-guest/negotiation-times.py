#!/usr/bin/python3
# Row 682, continuation 10: for every link from a camera node ("v4l2_input...") in a boot's journal (PipeWire's pw.link at
# info level), how long it stayed "negotiating": from "init -> negotiating" to its first transition out of negotiating
# ("negotiating -> allocating", or "negotiating -> init" when the format changed under it), or to its destroy.
# usage: negotiation-times.py JOURNAL
import re, sys, datetime
def ts(s): return datetime.datetime.fromisoformat(s).timestamp()
def hms(t): return datetime.datetime.fromtimestamp(t, datetime.timezone.utc).strftime('%H:%M:%S.%f')[:-3]
names, start, rows = {}, {}, []
for l in open(sys.argv[1], errors='replace'):
    if 'pw.link: (' not in l:
        continue
    f = l.split(None, 1)
    try:
        t = ts(f[0])
    except ValueError:
        continue
    m = re.search(r'pw.link: \((\d+)\.\d+\.\d+ -> (\d+)\.\d+\.\d+\) (.*)', l)
    if not m:
        continue
    key, rest = (m.group(1), m.group(2)), m.group(3)
    n = re.match(r'\(([^)]*)\) -> \(([^)]*)\)', rest)
    if n:
        names[key] = (n.group(1), n.group(2)); continue
    if not names.get(key, ('',))[0].startswith('v4l2_input'):
        continue
    s = re.match(r'(\w+) -> (\w+)', rest)
    if rest.startswith('destroy') and key in start:
        rows.append((start.pop(key), t, 'destroyed while negotiating', names[key][1])); continue
    if not s:
        continue
    if s.group(2) == 'negotiating':
        start[key] = t
    elif s.group(1) == 'negotiating' and key in start:
        rows.append((start.pop(key), t, 'negotiating -> ' + s.group(2), names[key][1]))
for t0, t1, what, peer in rows:
    print('%s  %7.3f s  %s  (%s)' % (hms(t0), t1 - t0, what, peer))
if rows:
    print('links %d; longest %.3f s; over 1 s: %d' % (len(rows), max(r[1] - r[0] for r in rows), sum(1 for r in rows if r[1] - r[0] > 1)))
