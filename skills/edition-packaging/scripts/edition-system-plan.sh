#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright 2026 Daniel Campos Ramos
# Make a throwaway container into an installed edition system for apt's upgrade plans, without installing it (row 682).
# A rig image that has the edition's apt sources but not its metapackage does not show what an upgrade does to a person's
# system: a package with an exact pin on the set under test (pipewire-bluez5-codec-aac on libspa-0.2-bluetooth) is not
# there, so the plan cannot remove it. Installing sparky-stereo for real takes about 3,400 packages and 10 GB of downloads.
# Instead, apt's own solution for installing PACKAGES is written into dpkg's status as installed, each package with the
# control record of the version apt chose; apt plans from that status alone (nothing is unpacked, so plan only: never run
# the upgrade itself afterwards), and `apt-get check` must pass.
# Run as root inside the container, after its sources name the edition's tree, Debian testing and deb-multimedia:
#   edition-system-plan.sh [i386]      (i386: PipeWire's 32-bit libraries too, as Steam's and Wine's set brings them)
# Environment: PACKAGES (default "sparky-stereo pipewire-bluez5-codec-aac").
# Adds what an installed edition's metapackage needs beside the edition's tree: Debian's contrib, non-free and
# non-free-firmware components (amd64-microcode) and SparkyLinux's repository (sparky-remsu), its key checked by
# fingerprint as the image build's apt-setup.sh checks it. Writes /tmp/added-packages.txt (what was added to the image).
set -euo pipefail
for f in /etc/apt/sources.list.d/*.sources; do
	grep -qE '^URIs: .*(debian.org|debian/)' "$f" && sed -i 's/^Components: main$/Components: main contrib non-free non-free-firmware/' "$f"
done
SPARKY_FPR=2517567C137975AC92300A385CA76B26C40956B8
python3 -c 'import urllib.request; r = urllib.request.Request("https://repo.sparkylinux.org/sparky-repo.asc", headers={"User-Agent": "apt-client"}); open("/tmp/sparky.asc", "wb").write(urllib.request.urlopen(r, timeout=60).read())'
got=$(gpg --show-keys --with-colons /tmp/sparky.asc 2>/dev/null | awk -F: '$1=="fpr"{print $10; exit}')
[ "$got" = "$SPARKY_FPR" ] || { echo "SparkyLinux key fingerprint $got, expected $SPARKY_FPR" >&2; exit 1; }
install -m644 /tmp/sparky.asc /etc/apt/trusted.gpg.d/sparky-repo.asc
printf 'Types: deb\nURIs: https://repo.sparkylinux.org/\nSuites: core tiamat\nComponents: main\nSigned-By: /etc/apt/trusted.gpg.d/sparky-repo.asc\n' \
	>/etc/apt/sources.list.d/sparky.sources
[ "${1:-}" = i386 ] && dpkg --add-architecture i386
apt-get -y update >/dev/null 2>&1
before=$(dpkg-query -W -f '${Package}:${Architecture}\n' | sort)
read -r -a want <<<"${PACKAGES:-sparky-stereo pipewire-bluez5-codec-aac}"
[ "${1:-}" = i386 ] && want+=(libpipewire-0.3-0t64:i386 libspa-0.2-modules:i386 gstreamer1.0-pipewire:i386)
echo "== the system: ${want[*]} on $(echo "$before" | wc -l) packages"
apt-get -s install "${want[@]}" >/tmp/system-solution.txt 2>&1 || { tail -n 20 /tmp/system-solution.txt; exit 1; }
! grep -q '^Remv' /tmp/system-solution.txt || { echo "the install itself removes packages" >&2; grep '^Remv' /tmp/system-solution.txt; exit 1; }
python3 - <<'PY'
import re, subprocess
inst = []
for line in open('/tmp/system-solution.txt'):
    m = re.match(r'^Inst (\S+) (?:\[\S+\] )?\((\S+) .*\[(\S+)\]\)', line)
    if m:
        inst.append(m.groups())
def stanzas(text):
    return [b for b in text.strip().split('\n\n') if b.strip()]
def field(st, name):
    m = re.search(r'^' + name + r': (.*)$', st, re.M)
    return m.group(1) if m else ''
status, order = {}, []
for st in stanzas(open('/var/lib/dpkg/status').read()):
    key = (field(st, 'Package'), field(st, 'Architecture'))
    status[key] = st
    order.append(key)
# one apt-cache call for every chosen version (one call each takes 0.3 s)
args = [f'{n.split(":")[0]}:i386={v}' if a == 'i386' else f'{n.split(":")[0]}={v}' for n, v, a in inst]
out = subprocess.run(['apt-cache', 'show'] + args, capture_output=True, text=True, check=True).stdout
records = {}
for st in stanzas(out):
    records.setdefault((field(st, 'Package'), field(st, 'Architecture'), field(st, 'Version')), st)
for name, version, arch in inst:
    pkg = name.split(':')[0]
    st = records.get((pkg, arch, version)) or records.get((pkg, 'all', version))
    assert st, (pkg, arch, version)
    lines = [l for l in st.split('\n') if not re.match(r'^(Filename|Size|MD5sum|SHA1|SHA256|SHA512|Description-md5|Status):', l)]
    lines.insert(1, 'Status: install ok installed')
    key = (pkg, field(st, 'Architecture'))
    if key not in status:
        order.append(key)
    status[key] = '\n'.join(lines)
open('/var/lib/dpkg/status', 'w').write('\n\n'.join(status[k] for k in order) + '\n')
print(f'{len(inst)} packages written into dpkg status as installed')
PY
apt-get check >/tmp/check.txt 2>&1 || { tail -n 15 /tmp/check.txt; exit 1; }
echo "apt-get check: clean"
comm -13 <(echo "$before") <(dpkg-query -W -f '${Package}:${Architecture}\n' | sort) >/tmp/added-packages.txt
echo "== added to the image: $(wc -l </tmp/added-packages.txt) packages (/tmp/added-packages.txt)"
