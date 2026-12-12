#!/bin/bash
# Row 682, continuation 11: where the processor goes while Kamoso runs its rows (kamosocap) in one camera state
# (KAMOSO_STATES, default never: MJPG 2592x1944 at 15): every second, each thread of Kamoso and of the PipeWire daemon with
# the processor time it used in that second (utime and stime from /proc/PID/task/TID/stat), into kamosocpu-STATE.tsv; at the
# end the threads that used the most, per phase of the row (from Kamoso's own log lines). For a guest of one processor
# (GUEST_SMP=1), where Kamoso's video and effect fail at that size.
. /kit/uvc-gadget-guest/rows/common.sh
s=${KAMOSO_STATES:-never}
out=/results/kamosocpu-$s.tsv
python3 - "$out" >/dev/null 2>&1 <<'PY' &
import os, sys, time
hz = os.sysconf('SC_CLK_TCK')
prev = {}
with open(sys.argv[1], 'w') as f:
    f.write('utc\tprocess\tpid\ttid\tthread\tcpu_s\n')
    while True:
        now = time.time()
        for pid in os.listdir('/proc'):
            if not pid.isdigit():
                continue
            try:
                comm = open(f'/proc/{pid}/comm').read().strip()
            except OSError:
                continue
            if comm not in ('kamoso', 'pipewire', 'wireplumber', 'Xvfb'):
                continue
            try:
                tids = os.listdir(f'/proc/{pid}/task')
            except OSError:
                continue
            for tid in tids:
                try:
                    st = open(f'/proc/{pid}/task/{tid}/stat').read()
                    name = open(f'/proc/{pid}/task/{tid}/comm').read().strip()
                except OSError:
                    continue
                fields = st[st.rindex(')') + 2:].split()
                ticks = int(fields[11]) + int(fields[12])
                key = (pid, tid)
                if key in prev and ticks > prev[key]:
                    f.write(f'{time.strftime("%H:%M:%S", time.gmtime(now))}\t{comm}\t{pid}\t{tid}\t{name}\t{(ticks - prev[key]) / hz:.2f}\n')
                prev[key] = ticks
        f.flush()
        time.sleep(1)
PY
sampler=$!
echo "processors in the guest: $(nproc)"
KAMOSO_STATES=$s bash "$K/rows/kamosocap.sh"
kill "$sampler" 2>/dev/null; wait "$sampler" 2>/dev/null
python3 - "$out" <<'PY'
import collections, sys
rows = [l.rstrip('\n').split('\t') for l in open(sys.argv[1])][1:]
tot = collections.Counter()
for utc, proc, pid, tid, name, cpu in rows:
    tot[(proc, name)] += float(cpu)
secs = len({r[0] for r in rows}) or 1
print(f'{secs} sampled seconds; processor seconds by thread (process/thread):')
for (proc, name), v in tot.most_common(15):
    print(f'  {proc}/{name}: {v:.1f} s ({100 * v / secs:.0f} % of the sampled time)')
PY
