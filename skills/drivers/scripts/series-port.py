#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""series-port.py: move the edition's kernel series onto a newer tag, one commit per series file (skill drivers,
references/kernel-next-rc-branch.md). Run inside the work tree at the new tag, as the user who owns it.

  series-port.py pick LIST STATE LOG
      LIST: 'SHA path' per line (one commit per series file, on the old base). Cherry-picks (-x) each commit after the
      line number in STATE onto HEAD, writes 'PICKED path' or 'EMPTY path' to LOG and the number to STATE, and stops at
      the first conflict (left in place; exit 1). After a resolution: commit, add 'CHANGED path (reason)' to LOG and
      the number to STATE yourself, then run pick again.
  series-port.py changed A B
      A and B are commits or patch files. Prints the changed lines (+ and -, file headers left out, sorted) that only
      one of them has; exit 0 when they are equal (a port by context only).
  series-port.py export BASE SERIES_DIR LIST NOTES OUT_DIR
      For each commit of BASE..HEAD, in order with LIST's paths: keep SERIES_DIR's file when it applies at its place
      and gives the commit's tree, else write OUT_DIR/path again (its header to '---', the note of NOTES for that
      path, the commit's diffstat and diff). NOTES: 'path<TAB>note' per line. Prints one line per file: keep|regen.
      LIST here is the list of the commits on the new tag (the export of a pick run: 'SHA path' per line).
"""
import os, re, subprocess, sys, tempfile


def git(*args, env=None, check=True):
    return subprocess.run(['git', *args], capture_output=True, text=True, errors='surrogateescape', env=env, check=check)


def pick(lst, state, log):
    rows = [l.split(None, 1) for l in open(lst) if l.strip()]
    n = int(open(state).read().strip()) if os.path.exists(state) else 0
    while n < len(rows):
        sha, path = rows[n][0], rows[n][1].strip()
        r = git('cherry-pick', '-x', sha, check=False)
        if r.returncode == 0:
            kind = 'PICKED'
        elif re.search(r'now empty|nothing to commit', r.stderr + r.stdout):
            git('cherry-pick', '--skip', check=False)
            kind = 'EMPTY'
        else:
            print(f'STOP at {n + 1}: {path}')
            print(git('diff', '--name-only', '--diff-filter=U').stdout, end='')
            return 1
        n += 1
        with open(log, 'a') as o:
            o.write(f'{kind:8} {path}\n')
        open(state, 'w').write(f'{n}\n')
    print(f'DONE {n}')
    return 0


def changed_lines(ref):
    text = open(ref, encoding='utf-8', errors='surrogateescape').read() if os.path.isfile(ref) else \
        git('show', '--format=', '--no-color', ref).stdout
    i = text.find('diff --git')
    text = text[i:] if i >= 0 else text
    return sorted(l.rstrip() for l in text.splitlines()
                  if l[:1] in '+-' and not l.startswith(('+++ ', '--- ')) and l not in ('---', '+++'))


def changed(a, b):
    la, lb = changed_lines(a), changed_lines(b)
    only_a = [l for l in la if l not in lb]
    only_b = [l for l in lb if l not in la]
    for l in only_a:
        print(f'< {l}')
    for l in only_b:
        print(f'> {l}')
    print(f'{len(only_a)} lines only in {a}, {len(only_b)} only in {b}')
    return 0 if not only_a and not only_b else 1


def export(base, series_dir, lst, notes_file, out_dir):
    rows = [l.split(None, 1) for l in open(lst) if l.strip()]
    commits = git('rev-list', '--reverse', f'{base}..HEAD').stdout.split()
    if [r[0] for r in rows] != commits:
        sys.exit(f'LIST does not name the commits of {base}..HEAD in order ({len(rows)} lines, {len(commits)} commits)')
    notes = dict(l.rstrip('\n').split('\t', 1) for l in open(notes_file) if '\t' in l) if notes_file != '-' else {}
    fd, idx = tempfile.mkstemp(prefix='series-port.', suffix='.index')
    os.close(fd)
    env = dict(os.environ, GIT_INDEX_FILE=idx)
    try:
        for sha, path in rows:
            path = path.strip()
            git('read-tree', f'{sha}^', env=env)
            old = os.path.join(series_dir, path)
            ok = os.path.exists(old) and git('apply', '--cached', old, env=env, check=False).returncode == 0
            same = ok and git('write-tree', env=env).stdout.strip() == git('rev-parse', f'{sha}^{{tree}}').stdout.strip()
            if same:
                print(f'keep\t{path}')
                continue
            head = []
            if os.path.exists(old):
                for line in open(old, encoding='utf-8', errors='surrogateescape'):
                    if line.rstrip('\n') == '---':
                        break
                    head.append(line)
            if path in notes:
                head.append(f'[{notes[path]}]\n')
            body = git('show', '--format=', '--stat', '-p', '--no-color', '--no-ext-diff', sha).stdout
            dest = os.path.join(out_dir, path)
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            with open(dest, 'w', encoding='utf-8', errors='surrogateescape') as o:
                o.write(''.join(head) + '---\n' + body)
            print(f'regen\t{path}')
    finally:
        os.unlink(idx)
    return 0


def main(argv):
    if len(argv) == 4 and argv[0] == 'pick':
        return pick(*argv[1:])
    if len(argv) == 3 and argv[0] == 'changed':
        return changed(*argv[1:])
    if len(argv) == 6 and argv[0] == 'export':
        return export(*argv[1:])
    sys.stderr.write(__doc__)
    return 2


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
