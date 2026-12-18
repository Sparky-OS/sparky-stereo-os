#!/usr/bin/env python3
"""check-translations.py [--root DIR] [--keep FILE] LANG [LANG...]
Reads DIR/out/LANG/part-NN.json and DIR/out/LANG/plurals.json against DIR/input/parts (DIR is the translation lane's folder; default the
folder above this script). One part file maps an id to a text; input/parts/part-NN.json holds rows {"id", "en", "pt_BR"} (pt_BR: the
reviewed language the others follow) and input/parts/plurals.json rows {"id", "en": {"text", "forms"}}.
--keep FILE: one term per line, the terms every language keeps as the maker wrote them (makers' menu names, formats). A term of
that list that is in the English text and in the reviewed language but not in a language is a WARN. Without the file no kept-term
guess is made (the guess from the overlap of English and Portuguese was wrong too often: "Use", "Magenta", "Mini-LED", "Makiem").
The bold check is part of this check: every text with ** is rendered by a CommonMark parser (markdown-it-py) and the bold runs
that come out are compared with the ones the writer meant and with the English count; an asterisk left on screen is a FAIL.
A FAIL is a fault of form.
A FAIL is a fault of form (a missing text, a lost placeholder, a wrong plural set). A WARN is a place to look at:
it may be right as it is. Never change a right translation to silence a line here: write the line and your reason
in out/LANG/DOUBTS.md instead. The last line printed is the verdict."""
import json, re, sys, os, glob
import html
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[1:]
def opt(name):
    if name in args:
        i = args.index(name); v = args[i + 1]; del args[i:i + 2]; return v
    return None
HERE = opt('--root') or HERE
KEEP = [l.strip() for l in open(opt('--keep'), encoding='utf-8') if l.strip()] if '--keep' in args else None
PLURALS = {'pl': ['one', 'few', 'many', 'other'], 'fr': ['one', 'many', 'other'], 'es': ['one', 'many', 'other'],
           'de': ['one', 'other'], 'ja': ['other'], 'ko': ['other'], 'zh-Hans': ['other'], 'zh-Hant': ['other']}
SPEC = re.compile(r'%(?:(\d+)\$)?(lld|ld|d|u|@|s|(?:\.\d+)?f|#@\w+@|arg)|%%')
TOKEN = re.compile(r'[A-Za-z0-9][A-Za-z0-9+.\-]*[A-Za-z0-9+]|[A-Za-z0-9]')
GENERIC = {'TV', 'TVs', 'OK', 'A', 'O', 'I'}

def specs(text):
    out, pos, pct = [], 0, 0
    for m in SPEC.finditer(text):
        if m.group(0) == '%%':
            pct += 1
            continue
        if m.group(2) == 'arg':
            out.append(('arg', 'arg'))
            continue
        pos = int(m.group(1)) if m.group(1) else pos + 1
        out.append((pos, m.group(2)))
    return sorted(out, key=str), pct

def kept(en, pt):
    if KEEP is None:
        return []
    return [t for t in KEEP if re.search(r'(?<![A-Za-z0-9])' + re.escape(t) + r'(?![A-Za-z0-9])', en)
            and re.search(r'(?<![A-Za-z0-9])' + re.escape(t) + r'(?![A-Za-z0-9])', pt)]

try:
    from markdown_it import MarkdownIt
    MD = MarkdownIt('commonmark')
except ImportError:
    MD = None

def bolds(t):
    h = MD.renderInline(t)
    got = [html.unescape(re.sub(r'<[^>]+>', '', x)) for x in re.findall(r'<strong>(.*?)</strong>', h, re.S)]
    return got, ('*' in re.sub(r'<[^>]+>', '', h)), t.split('**')[1::2]

def check(lang):
    fails, warns = [], []
    if lang not in PLURALS:
        return [f'{lang}: not one of {sorted(PLURALS)}'], []
    for src in sorted(glob.glob(os.path.join(HERE, 'input/parts/part-*.json'))):
        name = os.path.basename(src)
        rows = json.load(open(src, encoding='utf-8'))
        path = os.path.join(HERE, 'out', lang, name)
        if not os.path.exists(path):
            fails.append(f'{lang} {name}: file missing')
            continue
        try:
            got = json.load(open(path, encoding='utf-8'))
        except ValueError as e:
            fails.append(f'{lang} {name}: not JSON: {e}')
            continue
        ids = {str(r['id']) for r in rows}
        for extra in sorted(set(got) - ids):
            fails.append(f'{lang} {name}: id {extra} is not in this part')
        for r in rows:
            i, t = str(r['id']), got.get(str(r['id']))
            if not isinstance(t, str) or not t.strip():
                fails.append(f'{lang} {name} id {i}: no text')
                continue
            if '**' in r['en'] or '**' in t:
                if MD is None:
                    fails.append(f'{lang} {name} id {i}: bold not checked: pip install markdown-it-py')
                else:
                    want = len(bolds(r['en'])[0]); runs, stray, meant = bolds(t)
                    if len(runs) != want or stray or runs != meant:
                        fails.append(f'{lang} {name} id {i}: bold on screen {runs}, meant {meant}, English has {want}' + (', asterisks left on screen' if stray else ''))
            if specs(t) != specs(r['en']):
                fails.append(f'{lang} {name} id {i}: placeholders differ: English {specs(r["en"])} yours {specs(t)}')
            if t.count('\n') != r['en'].count('\n'):
                warns.append(f'{lang} {name} id {i}: {r["en"].count(chr(10))} line breaks in English, {t.count(chr(10))} in yours')
            for term in kept(r['en'], r['pt_BR']):
                if term not in t:
                    warns.append(f'{lang} {name} id {i}: Portuguese kept "{term}" as written, yours has no "{term}"')
            if t == r['en'] and len(re.findall(r'\b[a-z]{3,}\b', t)) >= 2 and r['pt_BR'] != r['en']:
                warns.append(f'{lang} {name} id {i}: the same as English')
            if len(r['en']) <= 24 and len(t) > max(len(r['pt_BR']), len(r['en'])) * 1.3 + 4 and lang in ('pl', 'fr', 'de', 'es'):
                warns.append(f'{lang} {name} id {i}: short text grew: English {len(r["en"])}, Portuguese {len(r["pt_BR"])}, yours {len(t)} letters')
    rows = json.load(open(os.path.join(HERE, 'input/parts/plurals.json'), encoding='utf-8'))
    path = os.path.join(HERE, 'out', lang, 'plurals.json')
    if not os.path.exists(path):
        fails.append(f'{lang} plurals.json: file missing')
    else:
        got = json.load(open(path, encoding='utf-8'))
        for r in rows:
            i, g = str(r['id']), got.get(str(r['id']))
            if not isinstance(g, dict) or not isinstance(g.get('text'), str) or not isinstance(g.get('forms'), dict):
                fails.append(f'{lang} plurals id {i}: needs {{"text": ..., "forms": {{...}}}}')
                continue
            if specs(g['text']) != specs(r['en']['text']):
                fails.append(f'{lang} plurals id {i}: placeholders of "text" differ: English {specs(r["en"]["text"])} yours {specs(g["text"])}')
            if sorted(g['forms']) != sorted(PLURALS[lang]):
                fails.append(f'{lang} plurals id {i}: forms must be exactly {PLURALS[lang]}, yours {sorted(g["forms"])}')
            for c, v in g['forms'].items():
                if not isinstance(v, str) or v.count('%arg') != 1:
                    fails.append(f'{lang} plurals id {i} form {c}: must hold %arg once')
    return fails, warns

total = 0
for lang in args or sorted(PLURALS):
    f, w = check(lang)
    for line in f:
        print('FAIL', line)
    for line in w:
        print('WARN', line)
    print(f'-- {lang}: {len(f)} fails, {len(w)} warnings to look at')
    total += len(f)
print(f'VERDICT: {"PASS" if not total else "FAIL"} ({total} fails)')
sys.exit(1 if total else 0)
