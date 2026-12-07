#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Resolve every conflict block of the given files by taking one side: --theirs (the commit being picked,
# the lines between ======= and >>>>>>>) or --ours (the tree it is picked onto). Used only where our own lines meet an upstream
# commit that removes or rewrites them; the edition's change is then put back in a patch of its own.
import sys


def resolve(path, keep):
    out, state, blocks = [], None, 0
    with open(path, encoding='utf-8') as f:
        lines = f.readlines()
    for line in lines:
        if line.startswith('<<<<<<< '):
            if state is not None:
                raise SystemExit(f'{path}: nested conflict')
            state = 'ours'
            blocks += 1
        elif line.startswith('||||||| ') and state == 'ours':
            state = 'base'
        elif line.startswith('=======') and state in ('ours', 'base'):
            state = 'theirs'
        elif line.startswith('>>>>>>> ') and state == 'theirs':
            state = None
        elif state is None or state == keep:
            out.append(line)
    if state is not None:
        raise SystemExit(f'{path}: unterminated conflict')
    with open(path, 'w', encoding='utf-8') as f:
        f.writelines(out)
    print(f'{path}: {blocks} conflict blocks resolved to {keep}')


if len(sys.argv) < 3 or sys.argv[1] not in ('--ours', '--theirs'):
    raise SystemExit('usage: conflict-side.py --ours|--theirs FILE...')
for p in sys.argv[2:]:
    resolve(p, sys.argv[1][2:])
