#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""rig-stall-probe.py OUT SECONDS [AT:COMMAND ...]: does the whole machine stop, and does a command stop it?

Starts one rig-clock (every RIG_CLOCK_MS, default 10 ms, CLOCK_MONOTONIC) pinned to each CPU (taskset -c N), runs each COMMAND at AT seconds
after the start (its start and end logged to OUT/actions.log as "START_NS END_NS EXIT COMMAND"), stops the clocks after
SECONDS and prints:
- every pause: a period in which the clocks of at least two CPUs all had a gap of more than GAP_MS (default 100) at
  once, with its start (UTC), length, how many CPUs stopped and the nearest command (seconds from its start);
- per command, the longest pause that began between its start and its end plus 0.5 s.
A pause in every CPU's clock is the machine stopping (all programs, the desktop included), not a program or a container.
Runs nothing but the clocks and the given commands; the commands are the caller's (read-only queries)."""
import bisect, datetime, json, os, shlex, subprocess, sys, time

out, seconds = sys.argv[1], float(sys.argv[2])
actions = []
for a in sys.argv[3:]:
    at, cmd = a.split(':', 1)
    actions.append((float(at), cmd))
GAP = float(os.environ.get('GAP_MS', '100')) * 1e6
CLOCK = os.environ.get('RIG_CLOCK', 'rig-clock')  # the flat-headset rig's fixture (ios/Tests/Rig/fixture/Clock.cpp)
os.makedirs(out, exist_ok=True)
ncpu = os.cpu_count()
offset = min(time.clock_gettime_ns(time.CLOCK_REALTIME) - time.clock_gettime_ns(time.CLOCK_MONOTONIC) for _ in range(9))
clocks = [subprocess.Popen(['taskset', '-c', str(c), CLOCK, os.path.join(out, f'cpu{c}.log'), os.environ.get('RIG_CLOCK_MS', '10')]) for c in range(ncpu)]
t0 = time.monotonic()
log = open(os.path.join(out, 'actions.log'), 'w')
for at, cmd in sorted(actions):
    while time.monotonic() - t0 < at:
        time.sleep(0.05)
    s = time.clock_gettime_ns(time.CLOCK_MONOTONIC)
    r = subprocess.run(shlex.split(cmd), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    e = time.clock_gettime_ns(time.CLOCK_MONOTONIC)
    log.write(f'{s} {e} {r.returncode} {cmd}\n'); log.flush()
while time.monotonic() - t0 < seconds:
    time.sleep(0.05)
for p in clocks:
    p.terminate()
for p in clocks:
    p.wait()
log.close()

utc = lambda ns: datetime.datetime.fromtimestamp((ns + offset) / 1e9, datetime.timezone.utc).strftime('%H:%M:%S.%f')[:-3] + 'Z'
gaps = []  # (start, end, cpu)
for c in range(ncpu):
    ts = [int(l) for l in open(os.path.join(out, f'cpu{c}.log')) if l.strip()]
    gaps += [(a, b, c) for a, b in zip(ts, ts[1:]) if b - a > GAP]
gaps.sort()
# Merge gaps that overlap into one pause; a pause counts the CPUs whose gaps overlap its core (the latest start to the
# earliest end of the gaps in it).
pauses = []
for a, b, c in gaps:
    if pauses and a < pauses[-1]['end']:
        p = pauses[-1]
        p['end'] = max(p['end'], b); p['coreStart'] = max(p['coreStart'], a); p['coreEnd'] = min(p['coreEnd'], b); p['cpus'].add(c)
    else:
        pauses.append({'start': a, 'end': b, 'coreStart': a, 'coreEnd': b, 'cpus': {c}})
acts = [tuple(l.split(' ', 3)) for l in open(os.path.join(out, 'actions.log'))]
acts = [(int(s), int(e), int(x), cmd.strip()) for s, e, x, cmd in acts]
report = []
for p in pauses:
    if len(p['cpus']) < 2:
        continue
    near = min(acts, key=lambda a: abs(p['coreStart'] - a[0]), default=None)
    report.append({'startUtc': utc(p['coreStart']), 'ms': round((p['coreEnd'] - p['coreStart']) / 1e6, 1),
                   'cpusStopped': len(p['cpus']), 'of': ncpu,
                   'nearestCommand': near[3] if near else None,
                   'secondsFromCommandStart': round((p['coreStart'] - near[0]) / 1e9, 3) if near else None})
    print(json.dumps(report[-1]))
for s, e, x, cmd in acts:
    inside = [r for r, p in zip([r for r in report], [p for p in pauses if len(p['cpus']) >= 2]) if s - 1e8 <= p['coreStart'] <= e + 5e8]
    longest = max((r['ms'] for r in inside), default=0)
    print(json.dumps({'command': cmd, 'startUtc': utc(s), 'tookMs': round((e - s) / 1e6, 1), 'exit': x,
                      'longestPauseMs': longest, 'allCpus': any(r['cpusStopped'] == ncpu for r in inside)}))
print(json.dumps({'summary': {'seconds': seconds, 'cpus': ncpu, 'pauses': len(report),
                              'pausesAllCpus': sum(1 for r in report if r['cpusStopped'] == ncpu)}}))
