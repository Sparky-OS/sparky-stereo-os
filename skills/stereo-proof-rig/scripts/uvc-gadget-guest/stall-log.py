#!/usr/bin/python3
# Row 682, continuation 10: read PipeWire's debug log of rows/stalllog.sh (pw.link, pw.node, spa.videoadapter and spa.v4l2
# at debug level, local time = UTC in the guest; rows/stalllog.sh, rows/qrlog.sh) and, for every negotiation of a link from the camera's node: how long it
# stayed negotiating, how many of the peer's formats the link tried ("do enum input N"), how many times the adapter read the
# follower's whole format list again ("updating peer formats"), how many enumerations of the follower began ("current
# mode", one per enumeration from its start with patch 0004), the adapter's have_format state, the format it ended with
# and the input index that matched. usage: stall-log.py LOG.gz (the camera's node ids are read from the node log)
import gzip, re, sys
cams = set()
ts = lambda s: sum(float(x) * m for x, m in zip(s.split(':'), (3600, 60, 1)))
cur = None; out = []
link_ptr = None
for l in gzip.open(sys.argv[1], 'rt', errors='replace'):
    m = re.match(r'\[(\w)\]\[([0-9:.]+)\] (\S+)\s+\|.*?\] (.*)', l)
    if not m:
        continue
    lvl, t, topic, msg = m.group(1), ts(m.group(2)), m.group(3), m.group(4)
    k = re.search(r'\(v4l2_input\S*-(\d+)\) ', msg)
    if k and k.group(1) != '0':
        cams.add(k.group(1))
    n = re.match(r'\((\d+)\.0\.0 -> (\d+)\.0\.0\) init -> negotiating', msg)
    if n and n.group(1) in cams:
        cam = n.group(1)
        cur = dict(held=None, size=None, t0=t, cam=cam, peer=n.group(2), tries=0, rereads=0, follower=0, unchanged=0, changed=0, last_input=None, end=None, fmt=None, have_format=set(), t1=None)
        continue
    if cur is None:
        continue
    if topic == 'pw.link':
        k = re.search(r': do enum input (\d+)', msg)
        if k:
            cur['tries'] += 1; cur['last_input'] = int(k.group(1)); continue
        k = re.match(r'\(%s\.0\.0 -> %s\.0\.0\) negotiating -> (\w+)' % (cur['cam'], cur['peer']), msg)
        if k:
            cur['t1'] = t; cur['end'] = 'negotiating -> ' + k.group(1); out.append(cur); cur = None; continue
        k = re.match(r'\(%s\.0\.0 -> %s\.0\.0\) destroy' % (cur['cam'], cur['peer']), msg)
        if k:
            cur['t1'] = t; cur['end'] = 'destroyed'; out.append(cur); cur = None; continue
        k = re.search(r'Spa:Enum:(?:VideoFormat|MediaSubtype):(\w+)', msg)
        if k and lvl == 'I' and cur['fmt'] is None and 'MediaSubtype:raw' not in msg:
            cur['fmt'] = k.group(1)
        k = re.search(r'Rectangle (\d+x\d+)', msg)
        if k and lvl == 'I' and cur.get('size') is None:
            cur['size'] = k.group(1)
    elif topic == 'spa.videoadapter':
        if msg.startswith('updating peer formats'):
            cur['rereads'] += 1
        k = re.search(r"first format (unchanged|changed)", msg)
        if k:
            cur[k.group(1)] += 1
        k = re.search(r'have_format:(\d)', msg)
        if k:
            cur['have_format'].add(k.group(1))
    elif topic == 'spa.v4l2' and 'current mode' in msg:
        cur['follower'] += 1
        k = re.search(r'current mode (\S+ \S+) at (\S+) s', msg)
        if k:
            cur['held'] = k.group(1) + ' ' + k.group(2)
def hms(s): return '%02d:%02d:%06.3f' % (s // 3600, (s % 3600) // 60, s % 60)
print('UTC start     | negotiating | inputs tried | full re-reads | follower enumerations | first format same/changed | ended | format | held mode last read')
for c in out:
    print('%s | %8.3f s | %5d | %6d | %6d | %d/%d | %s | %s %s | %s' % (hms(c['t0']), c['t1'] - c['t0'], c['tries'], c['rereads'], c['follower'], c['unchanged'], c['changed'], c['end'], c['fmt'], c['size'], c['held']))
if out:
    print('negotiations %d; longest %.3f s; full re-reads %d in all' % (len(out), max(c['t1'] - c['t0'] for c in out), sum(c['rereads'] for c in out)))
