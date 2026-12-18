#!/usr/bin/env python3
"""check-bold.py FILE...: parses each Markdown file whole, as CommonMark, and lists the source lines of every
paragraph, heading or list item whose rendered text still shows a literal ** (bold that did not close).
The whole file is parsed, never one line at a time: a bold part may run over two source lines. Exit 1 when any is found."""
import sys
from markdown_it import MarkdownIt
md = MarkdownIt('commonmark')
bad = 0
for path in sys.argv[1:]:
    hits = []
    for tok in md.parse(open(path, encoding='utf-8').read()):
        if tok.type != 'inline' or not tok.children:
            continue
        if any(c.type == 'text' and '**' in c.content for c in tok.children):
            a, b = tok.map
            hits.append(a + 1 if b - a <= 1 else '%d-%d' % (a + 1, b))
    print('%s: %d block(s)%s' % (path.split('/')[-1], len(hits), (' ' + str(hits)) if hits else ''))
    bad += len(hits)
print('VERDICT: PASS' if not bad else 'VERDICT: FAIL (%d blocks)' % bad)
sys.exit(1 if bad else 0)
