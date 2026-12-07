#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""upstream-chain-patches.py TREE BASE UPSTREAM_BARE OUT_DIR NOTES_JSON LAST_UPDATE PREFIX ORIGIN_BASE BRANCHES

Quilt patches from a scratch git tree of a patched source onto which upstream commits were cherry-picked with -x
(skill edition-packaging, carrying-upstream-stable-fixes.md): one patch per commit of BASE..HEAD, named PREFIX-NNNN-subject.
A carried commit keeps upstream's message (the line -x added is dropped: Origin names that commit), its author and
co-authors by name only, and gets DEP-3 lines: Origin (ORIGIN_BASE + full hash), Author, Applied-Upstream (the first
release tag, the first pre-release tag where it differs, and the BRANCHES of the comma-separated list that hold it),
Last-Update, and one sentence: "Carried unchanged: ..." when its added and removed lines equal upstream's, or the
NOTES_JSON entry for its 10-character hash, which must start with "Adapted" when they differ (the tool stops otherwise).
A commit without a -x line is the edition's own: its header gets Origin: vendor, Forwarded: no and Last-Update. Writes OUT_DIR/series. First used for KWin
+stereo3d74 (rows 642 and 1105): PREFIX s74, ORIGIN_BASE https://invent.kde.org/plasma/kwin/-/commit/,
BRANCHES master,Plasma/6.8,Plasma/6.7; tags vX.Y.Z with Z of 80 and above are KDE's pre-releases.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

if len(sys.argv) != 10:
    sys.exit(__doc__)
tree, base, upstream, out, notes_file, last_update, prefix, origin_base, branch_list = sys.argv[1:10]
wanted_branches = branch_list.split(',')
notes = json.loads(Path(notes_file).read_text())


def git(repo, *args):
    return subprocess.run(['git', '-C', repo, *args], check=True, capture_output=True, text=True).stdout


def changed_lines(diff):
    # the +/- lines of each file, without hunk positions or context: what the commit changes
    files, cur = {}, None
    for line in diff.splitlines():
        if line.startswith('diff --git '):
            cur = line.split(' b/', 1)[1]
            files[cur] = []
        elif cur and (line.startswith('+') or line.startswith('-')) and not line.startswith(('+++ ', '--- ')):
            files[cur].append(line)
    return files


def first_tag(h):
    tags = git(upstream, 'tag', '--contains', h, '--sort=version:refname').split()
    tags = [t for t in tags if re.fullmatch(r'v\d+\.\d+\.\d+', t)]
    final = [t for t in tags if int(t.split('.')[2]) < 80]
    return (final[0] if final else None), (tags[0] if tags else None)


commits = git(tree, 'rev-list', '--reverse', f'{base}..HEAD').split()
Path(out).mkdir(parents=True, exist_ok=True)
names = []
for i, c in enumerate(commits, 1):
    msg = git(tree, 'log', '-1', '--format=%B', c)
    picked = re.findall(r'^\(cherry picked from commit ([0-9a-f]{40})\)$', msg, re.M)
    patch = git(tree, 'format-patch', '-1', '--stdout', '--zero-commit', '--no-signature', '--keep-subject', c)
    subject = git(tree, 'log', '-1', '--format=%s', c)
    slug = re.sub(r'[^A-Za-z0-9]+', '-', subject).strip('-')[:52].rstrip('-')
    name = f'{prefix}-{i:04d}-{slug}.patch'
    head, sep, rest = patch.partition('\n---\n')
    if not sep:
        raise SystemExit(f'{c}: no --- line')
    if picked:
        up = picked[-1]
        # the line git cherry-pick -x added names the commit Origin names; upstream's own lines stay
        head = re.sub(r'\n?\(cherry picked from commit ' + up + r'\)\n?', '\n', head)
        author = git(upstream, 'log', '-1', '--format=%an', up).strip()
        final, first = first_tag(up)
        branches = [b.strip().lstrip('* ') for b in git(upstream, 'branch', '--contains', up).splitlines()]
        on = [b for b in wanted_branches if b in branches]
        same = changed_lines(git(upstream, 'show', '--format=', up)) == changed_lines(git(tree, 'show', '--format=', c))
        note = notes.get(up[:10])
        if note is None:
            note = ('Carried unchanged: its changed lines are upstream\'s, applied to the edition\'s tree with offsets.'
                    if same else None)
        if note is None:
            raise SystemExit(f'{up[:10]}: its changed lines differ from upstream\'s and no note says why')
        if same is False and not note.startswith('Adapted'):
            raise SystemExit(f'{up[:10]}: differs from upstream and its note does not start with Adapted')
        applied = f'{final or first}'
        if final and first and final != first:
            applied += f' (first in {first})'
        applied += f', {up[:10]} ({", ".join(on)})'
        dep3 = (f'\n{note}\n\nOrigin: upstream, {origin_base}{up}\n'
                f'Author: {author}\nApplied-Upstream: {applied}\nLast-Update: {last_update}\n\n'
                'Assisted-by: Claude Opus 5.5 via Claude Code')
        head = re.sub(r'^From: (.*?) <[^>]*>$', r'From: \1', head, count=1, flags=re.M)
        head = re.sub(r'^(Co-authored-by|Co-Authored-By): (.*?) *<[^>]*>$', r'\1: \2', head, flags=re.M)
        head = head.rstrip('\n') + '\n' + dep3
    else:
        own = '\nOrigin: vendor\nForwarded: no\nLast-Update: ' + last_update + '\n'
        if '\nAssisted-by: ' in head:
            head = head.replace('\nAssisted-by: ', own + '\nAssisted-by: ', 1)
        else:
            head = head.rstrip('\n') + '\n' + own
    patch = head + sep + rest
    if picked and re.search(r'<[^>@\s]+@[^>\s]+>', patch.split('\n---\n', 1)[0]):
        raise SystemExit(f'{name}: an address is left in the header of a carried commit')
    (Path(out) / name).write_text(patch)
    names.append(name)
    print(name)
Path(out, 'series').write_text('\n'.join(names) + '\n')
