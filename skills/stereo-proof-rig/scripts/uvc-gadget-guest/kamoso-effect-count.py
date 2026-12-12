#!/usr/bin/env python3
"""Row 682, continuation 12: read boots of the kamosoeffect row (Kamoso's effect step repeated) and of the memptrhold row.

usage: kamoso-effect-count.py RUN...   (each RUN a boot's folder from rig.sh)

Per boot: the set (installed.txt), the effect choices made, Kamoso's starts, its crashes with the kernel's line for each (the
thread, the library, the address), and from GStreamer's pipewiresrc log of each start (kamoso-effect-gst-N.log.gz, when the
run folder's kamoso-gst-debug asked for pipewiresrc at level 5): how often PipeWire took the link's buffers away while a frame
was still held downstream ("remove buffer ... queued: 0"), and how often pipewiresrc's negotiation ended at its 30 s timeout
("error during negotiation", the remaining case of continuation 11). For a memptrhold boot, its cycles and faults.
"""
import gzip
import pathlib
import re
import sys


def read(p):
    try:
        if p.suffix == '.gz':
            return gzip.open(p, 'rt', errors='replace').read()
        return p.read_text(errors='replace')
    except OSError:
        return ''


def boot(run):
    run = pathlib.Path(run)
    inst = read(run / 'installed.txt')
    pw = re.search(r'^pipewire (\S+)', inst, re.M)
    km = re.search(r'^kamoso (\S+)', inst, re.M)
    cam = re.search(r'^sparky-stereo-camera (\S+)', inst, re.M)
    out = read(run / 'kamosoeffect.txt')
    smp = re.search(r'processors in the guest: (\d+)', out)
    summ = re.search(r'kamosoeffect (\S+): (\d+) effect choices, Kamoso started (\d+) time\(s\), (\d+) crash', out)
    crashes = re.findall(r'^  crash (.*)$', out, re.M)
    held = negfail = 0
    for g in sorted(run.glob('kamoso-effect-gst-*.log.gz')):
        t = read(g)
        held += len(re.findall(r'remove buffer \S+, queued: 0', t))
        negfail += len(re.findall(r'wait_negotiated:.*error during negotiation', t))
    name = run.name
    if summ:
        print(f'{name}: PipeWire {pw.group(1) if pw else "?"}, Kamoso {km.group(1) if km else "?"}, Camera page '
              f'{cam.group(1) if cam else "?"}; {smp.group(1) if smp else "?"} processor(s), state {summ.group(1)}: '
              f'{summ.group(2)} effect choices, {summ.group(3)} Kamoso start(s), {summ.group(4)} crash(es); buffers taken '
              f'away while a frame was held downstream: {held}; negotiations ended at the 30 s timeout: {negfail}')
        for c in crashes:
            print(f'  crash {c}')
    mem = read(run / 'memptrhold.txt')
    for line in re.findall(r'^(?:cycle \d+: .*|(?:PASS|FAIL) memptrhold.*)$', mem, re.M):
        print(f'{name}: {line[:300]}')
    if not summ and not mem:
        print(f'{name}: no kamosoeffect or memptrhold output')


for r in sys.argv[1:]:
    boot(r)
