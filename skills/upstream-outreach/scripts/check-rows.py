#!/usr/bin/env python3
"""Proves every text a rows-LANG.tsv line quotes is in the recorded screen of the step that line names.

usage: check-rows.py RUNS ROWS_DIR [--runs LANG=tag,tag ...]
A rows file has the columns language, size, picture, what I saw. The picture column is one picture
("13-tv-home") or a range ("04-welcome-3 to 09-add-screen-2"). Every text in straight double quotes in
the last column must occur in a label of the screen trees (RUNS/TAG-u/*.tree.txt) of those pictures.
A text read only from the picture (a headline the accessibility tree does not carry) is written in
single angle quotes, ‹like this›, and must be a text of the catalogue (--catalogue FILE) in that language.
Prints one line per missing text and ends with VERDICT: PASS or FAIL with counts; exit 1 on FAIL.
"""
import re, sys, glob, os

runs, rowsdir = sys.argv[1], sys.argv[2]
extra = {}
if '--runs' in sys.argv:
    for kv in sys.argv[sys.argv.index('--runs') + 1:]:
        k, v = kv.split('=')
        extra[k] = v.split(',')
LABEL = re.compile(r"(?:label|placeholderValue): '((?:[^'\\]|\\.)*)'|value: ((?:[^,}\n]|\\.)*)")

def norm(s):
    s = s.replace('’', "'").replace('‘', "'").replace('“', '"').replace('”', '"')
    return re.sub(r'\s+', ' ', s).strip().lower()

def trees(tag, lo, hi):
    out = []
    for t in glob.glob(f'{runs}/{tag}-u/{tag}-*.tree.txt'):
        m = re.match(rf'.*/{re.escape(tag)}-(\d+)-', t)
        if m and lo <= int(m.group(1)) <= hi: out.append(t)
    return sorted(out)

def text_of(files):
    parts = []
    for f in files:
        for m in LABEL.finditer(open(f, errors='replace').read()):
            parts.append(m.group(1) or m.group(2) or '')
    return norm(' \n '.join(parts))

import json
def catalogue_values(path):
    vals = {}
    def walk(o, lang):
        if isinstance(o, dict):
            if 'value' in o and isinstance(o['value'], str) and lang: vals.setdefault(lang, []).append(norm(o['value']))
            for k, v in o.items(): walk(v, k if k in LANGS else lang)
        elif isinstance(o, list):
            for v in o: walk(v, lang)
    walk(json.load(open(path)), None)
    return vals
LANGS = {'es','fr','de','pl','ja','ko','zh-Hans','zh-Hant','pt-BR','en'}
CAT = catalogue_values(sys.argv[sys.argv.index('--catalogue') + 1]) if '--catalogue' in sys.argv else {}
if '--catalogue' in sys.argv: sys.argv.remove(sys.argv[sys.argv.index('--catalogue') + 1]); sys.argv.remove('--catalogue')
checked = fails = rows = 0
for rf in sorted(glob.glob(f'{rowsdir}/rows-*.tsv')):
    lang = os.path.basename(rf)[5:-4]
    if lang in ('find', 'largest'): continue
    tags = extra.get(lang, [lang])
    for ln, line in enumerate(open(rf, encoding='utf-8').read().splitlines()[1:], 2):
        c = line.split('\t')
        if len(c) < 4: continue
        rows += 1
        nums = [int(x) for x in re.findall(r'(?:^|\s)(\d{2})-', c[2])]
        if not nums: print(f'{os.path.basename(rf)}:{ln}: no picture number in "{c[2]}"'); fails += 1; continue
        lo, hi = min(nums), max(nums)
        text = ''
        for t in tags: text += ' \n ' + text_of(trees(t, lo, hi))
        for q in re.findall(r'\u2039([^\u203a]+)\u203a', c[3]):
            checked += 1
            if not any(re.sub(r'\s', '', norm(q.rstrip('.\u2026'))) in re.sub(r'\s', '', v) for v in CAT.get(lang, [])):
                fails += 1
                print(f'{os.path.basename(rf)}:{ln}: \u2039{q}\u203a is not a text of the catalogue in {lang}')
        # a quote may list several texts of the page: "A / B / C", "A · B", "A [B]"
        for q0 in re.findall(r'"([^"]+)"', c[3]):
          for q in [x for x in re.split(r' / | \[| · |\] ?|\[', q0) if x.strip()]:
            checked += 1
            if norm(q.rstrip('.…')) not in text:
                fails += 1
                where = [os.path.basename(t)[:-9] for tg in tags for t in trees(tg, 0, 999)
                         if norm(q.rstrip('.…')) in text_of([t])]
                print(f'{os.path.basename(rf)}:{ln}: "{q}" (of "{q0}") is not in the recorded screen of {c[2]} ({"+".join(tags)}); '
                      + ('it is on: ' + ', '.join(where[:4]) if where else 'it is on no recorded screen of the run'))
print(f'VERDICT: {"PASS" if fails == 0 else "FAIL"} ({fails} fails, {checked} quoted texts checked, {rows} rows)')
sys.exit(1 if fails else 0)
