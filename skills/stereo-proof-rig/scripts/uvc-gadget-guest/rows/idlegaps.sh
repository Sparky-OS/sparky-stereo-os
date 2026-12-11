#!/bin/bash
# Row 682, continuation 9 (measurement): every time the camera's node went idle since rows/idlelog.sh, from PipeWire's own
# log (pw.node at info level: "(NAME-ID) running -> idle"), with how long it stayed idle and what came next: running again
# (a program relinked or changed mode: the gap a suspend timeout must outlast) or suspended (WirePlumber's suspend after
# its five seconds: a program's end). Prints each gap and the longest idle time that ended in running.
. /kit/uvc-gadget-guest/rows/common.sh
since=$(cut -d. -f1 /results/idlelog.start 2>/dev/null || echo 0)
journalctl --no-pager -o short-unix _UID=1000 --since "@$since" 2>/dev/null | grep -E 'v4l2_input[^ ]*\) [a-z]+ -> [a-z]+' >/tmp/idle-lines.txt
echo "camera node state changes: $(wc -l </tmp/idle-lines.txt)"
python3 - /tmp/idle-lines.txt <<'PY'
import re, sys
ev = []
for l in open(sys.argv[1]):
    m = re.match(r'(\d+\.\d+) .*\((v4l2_input[^ ]*)-(\d+)\) ([a-z]+) -> ([a-z]+)', l)
    if m:
        ev.append((float(m.group(1)), m.group(2) + '-' + m.group(3), m.group(4), m.group(5)))
longest = 0.0
gaps = []
for i, (t, n, a, b) in enumerate(ev):
    if b != 'idle':
        continue
    nxt = next(((t2, b2) for (t2, n2, a2, b2) in ev[i + 1:] if n2 == n), None)
    if nxt is None:
        gaps.append((t, n, a, None, None)); continue
    d = nxt[0] - t
    gaps.append((t, n, a, d, nxt[1]))
    if nxt[1] == 'running':
        longest = max(longest, d)
for t, n, a, d, b in gaps:
    print('idle at %.3f (%s, from %s): %s' % (t, n, a, 'still idle at the end' if d is None else '%.3f s, then %s' % (d, b)))
print('LONGEST idle that ended in running: %.3f s' % longest)
PY
D=/home/person/.config/systemd/user/pipewire.service.d
echo "-- WirePlumber's suspends of the camera (the Camera page's hook, WirePlumber's own timer)"
journalctl --no-pager -o short-precise _UID=1000 --since "@$since" 2>/dev/null | grep -E 'the camera is suspended|was idle for a while' | cut -c1-200 | tail -n 40
P rm -f $D/idle-log.conf /home/person/.config/systemd/user/wireplumber.service.d/idle-log.conf
P systemctl --user daemon-reload
P systemctl --user restart pipewire wireplumber
sleep 3
row idlegaps 0 "read from PipeWire's node log (the gaps above)"
