#!/usr/bin/env python3
"""compare.py BASE_STAGE NEW_STAGE: each package of the new stage against the base stage's package of the same name: the
paths it installs (versions in the names made equal), and for the shared libraries the dynamic symbols they define, so a
lost export (an ABI break) shows. Reads the archives with dpkg-deb and nm only; prints Markdown."""
import os, re, subprocess, sys, tempfile

base, new = sys.argv[1:3]


def debs(stage):
    found = {}
    for root, _, files in os.walk(stage):
        for name in files:
            if name.endswith('.deb'):
                found[name.split('_')[0]] = os.path.join(root, name)
    return found


def paths(deb):
    out = subprocess.run(['dpkg-deb', '-c', deb], check=True, capture_output=True, text=True).stdout
    names = set()
    for line in out.splitlines():
        name = line.split(None, 5)[5].split(' -> ')[0]
        names.add(re.sub(r'1\.2[45]\.[01]|stereo3d1[23]', 'V', name))
    return names


def exports(deb):
    result = {}
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(['dpkg-deb', '-x', deb, tmp], check=True)
        for root, _, files in os.walk(tmp):
            for name in files:
                path = os.path.join(root, name)
                if '.so' in name and not os.path.islink(path):
                    out = subprocess.run(['nm', '-D', '--defined-only', path], capture_output=True, text=True).stdout
                    result[re.sub(r'\.so\.\d+\.\d+\.\d+$', '.so', name)] = {l.split()[-1] for l in out.splitlines() if l.strip()}
    return result


old, now = debs(base), debs(new)
print('| Package | Paths, base and new | Paths gone | Paths new | Exports gone | Exports new |')
print('|---|---|---|---|---|---|')
for name in sorted(now):
    if name not in old:
        print('| %s | no base package | | | | |' % name)
        continue
    a, b = paths(old[name]), paths(now[name])
    gone, added = sorted(a - b), sorted(b - a)
    ea, eb = exports(old[name]), exports(now[name])
    lost = sorted(s for lib in ea for s in ea[lib] - eb.get(lib, set()))
    gained = sorted(s for lib in eb for s in eb[lib] - ea.get(lib, set()))
    print('| %s | %d, %d | %s | %s | %s | %s |' % (name, len(a), len(b), ', '.join(gone) or 'none', ', '.join(added) or 'none',
                                                  ', '.join(lost) or 'none', ' '.join(gained) if gained else 'none'))
