#!/usr/bin/env python3
"""summary.py OUT: what each row of rows.sh showed, one block per row folder, read from the collected files.

Where a case says who acted (connector.txt: a or b), the RECEIVING SIDE comes first: the other computer's collections once
sound was connected, so the computer whose person did nothing is never read past.

For every collection (LABEL-a, LABEL-b): each notification (application, title, buttons) and each button pressed, the
default output and input, each Bluetooth card's active profile with its description, the Bluetooth sound nodes with their profile and codec, BlueZ's policy lines (fallback connection,
the edition's "a computer, no fallback"), and from the HCI trace since boot the connections created, the connections
completed and the user confirmations asked. Then the short text files a case leaves at its top (calls, lists, readings).
"""
import json
import re
import sys
from pathlib import Path


def notifications(path):
    out = []
    try:
        lines = path.read_text(errors='replace').splitlines()
    except OSError:
        return ['  (no notify.log)']
    for line in lines:
        try:
            e = json.loads(line)
        except ValueError:
            continue
        if e.get('event') == 'notify':
            out.append('  %s notify %s | %s | %s' % (e.get('time', '')[11:19], e.get('app'), e.get('summary'), e.get('buttons')))
        elif e.get('event') == 'pressed':
            out.append('  %s pressed %s' % (e.get('time', '')[11:19], e.get('button')))
    return out or ['  no notification']


def first(path, pattern):
    try:
        for line in path.read_text(errors='replace').splitlines():
            if re.search(pattern, line):
                return line.strip()
    except OSError:
        pass
    return ''


def count(path, pattern):
    try:
        return len(re.findall(pattern, path.read_text(errors='replace'), re.M))
    except OSError:
        return 0


def collection(folder):
    print(' %s' % folder.name)
    for line in notifications(folder / 'notify.log'):
        print(line)
    print('  output %s, input %s' % (
        (first(folder / 'sinks.txt', r'^default:') or 'default: (not read)').split(':', 1)[1].strip(),
        (first(folder / 'sinks.txt', r'^default input:') or 'default input: (not read)').split(':', 1)[1].strip()))
    try:
        for line in (folder / 'cards.txt').read_text(errors='replace').splitlines():
            if line.strip():
                print('  card %s' % line.strip())
    except OSError:
        pass
    try:
        for line in (folder / 'pwcards.txt').read_text(errors='replace').splitlines():
            if 'Audio/' in line and 'midi' not in line.lower():
                print('  %s' % line.strip())
    except OSError:
        pass
    bt = folder / 'bluetoothd.log'
    print('  bluetoothd: fallback timers expired %d, "a computer, no fallback" %d' % (
        count(bt, r'Grace period expired'), count(bt, r'a computer, no fallback')))
    hci = folder / 'hci.txt'
    print('  hci since boot: Create Connection %d, Connect Complete %d, User Confirmation Request %d' % (
        count(hci, r'HCI Command: Create Connection \('), count(hci, r'HCI Event: Connect Complete'),
        count(hci, r'HCI Event: User Confirmation Request')))


def row(folder):
    print('=== %s' % folder.name)
    out = folder.parent / (folder.name + '.out')
    if out.exists():
        tail = [l for l in out.read_text(errors='replace').splitlines() if l.strip()][-3:]
        print(' case output: %s' % ' / '.join(tail))
    for f in sorted(folder.glob('*.txt')):
        if f.stat().st_size > 4000:
            continue
        text = [l.rstrip() for l in f.read_text(errors='replace').splitlines() if l.strip()][:8]
        print(' %s: %s' % (f.name, ' / '.join(text)[:600]))
    if (folder / 'gdb.txt').exists():
        print(' gdb: signals received %d, cores %d' % (count(folder / 'gdb.txt', r'received signal'),
                                                       len(list(folder.glob('*core*')))))
    # the receiving side first: the computer whose person did not act, in every collection where sound was connected
    acted = (folder / 'connector.txt').read_text().strip() if (folder / 'connector.txt').exists() else ''
    if acted in ('a', 'b'):
        other = 'b' if acted == 'a' else 'a'
        print(' RECEIVING SIDE: %s (%s pressed or started the sound)' % (other.upper(), acted.upper()))
        for c in sorted(p for p in folder.iterdir() if p.is_dir() and p.name.endswith('-' + other)
                        and re.match(r'(connected|sound|linked|after-login|after-link|ended|disconnected)-', p.name)):
            collection(c)
        print(' all collections:')
    for c in sorted(p for p in folder.iterdir() if p.is_dir() and re.search(r'-[ab]$|^ten-minutes', p.name)):
        collection(c)


def main():
    out = Path(sys.argv[1])
    for folder in sorted(p for p in out.iterdir() if p.is_dir()):
        row(folder)
        print()


if __name__ == '__main__':
    main()
