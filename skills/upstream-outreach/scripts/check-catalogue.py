#!/usr/bin/env python3
"""check-catalogue.py CATALOGUE.xcstrings [--base pt-BR] [--langs es,fr,...] [--out FILE.tsv]
Reads a string catalogue and proves, per language: every key that has the base language has the language too, every
text is "translated", the placeholders equal the English ones in kind and number, and the plural categories are the
language's own (CLDR as Apple uses them). Prints counts per language and ends with a verdict line. Writes nothing
but --out."""
import json, re, sys, collections
args = sys.argv[1:]
def opt(name, default):
    return args[args.index(name) + 1] if name in args else default
path = args[0]
base = opt('--base', 'pt-BR')
langs = opt('--langs', 'es,fr,de,pl,ja,ko,zh-Hans,zh-Hant').split(',')
CATS = {'pt-BR': {'one', 'many', 'other'}, 'es': {'one', 'many', 'other'}, 'fr': {'one', 'many', 'other'},
        'de': {'one', 'other'}, 'en': {'one', 'other'}, 'pl': {'one', 'few', 'many', 'other'},
        'ja': {'other'}, 'ko': {'other'}, 'zh-Hans': {'other'}, 'zh-Hant': {'other'}}
SPEC = re.compile(r'%(?:(\d+)\$)?[-+ 0#]*\d*(?:\.\d+)?(?:ll|l|h|q|z)?([@dDuUxXoOfFeEgGcCsSp])|%#@\w+@|%arg|%%')
def holes(text):
    out = collections.Counter()
    for m in SPEC.finditer(text):
        t = m.group(0)
        if t == '%%':
            continue
        out['arg' if t == '%arg' else 'var' if t.startswith('%#@') else m.group(2)] += 1
    return out
def units(loc):
    """every (label, text) of a localization: its own text and each plural text"""
    if not loc:
        return []
    out = []
    if 'stringUnit' in loc:
        out.append(('', loc['stringUnit']))
    for name, sub in (loc.get('substitutions') or {}).items():
        for cat, v in sub.get('variations', {}).get('plural', {}).items():
            out.append((f'{name}.{cat}', v['stringUnit']))
    for cat, v in (loc.get('variations') or {}).get('plural', {}).items():
        out.append((f'plural.{cat}', v['stringUnit']))
    return out
cat = json.load(open(path, encoding='utf-8'))
fails, rows = [], []
count = {l: collections.Counter() for l in langs}
for key, entry in cat['strings'].items():
    locs = entry.get('localizations') or {}
    if base not in locs:
        continue
    en = locs.get('en') or {'stringUnit': {'value': key}}
    en_units = dict(units(en)) if units(en) else {'': {'value': key}}
    en_main = en_units.get('', {'value': key})['value']
    base_units = dict(units(locs[base]))
    for lang in langs:
        loc = locs.get(lang)
        if not loc:
            fails.append((lang, key, 'missing'))
            count[lang]['missing'] += 1
            continue
        us = dict(units(loc))
        for label, u in us.items():
            count[lang]['texts'] += 1
            if u.get('state') != 'translated':
                fails.append((lang, key, f'{label} state {u.get("state")}'))
            ref = en_units.get(label, en_units.get('', {'value': key}))['value']
            if label and label not in en_units:                     # a plural category English has not: compare to its "other"
                ref = next((v['value'] for k2, v in en_units.items() if k2.endswith('.other')), ref)
            if holes(u['value']) != holes(ref) and not label.split('.')[-1:] == ['zero']:
                fails.append((lang, key, f'{label} placeholders {dict(holes(u["value"]))} against {dict(holes(ref))}'))
                count[lang]['placeholder'] += 1
        want = CATS[lang]
        have = {l.split('.')[-1] for l in us if '.' in l}
        if have and have != want:
            fails.append((lang, key, f'plural categories {sorted(have)} against {sorted(want)}'))
            count[lang]['plural'] += 1
        if set(us) and set(base_units) and not any('.' in l for l in us) and any('.' in l for l in base_units):
            fails.append((lang, key, 'plain text where the base language has plural variations'))
        if not us:
            fails.append((lang, key, 'no text'))
for l in langs:
    c = count[l]
    print(f'{l}\ttexts {c["texts"]}\tmissing {c["missing"]}\tplaceholder mismatches {c["placeholder"]}\tplural mismatches {c["plural"]}')
for f in fails[:60]:
    print('FAIL', *f, sep='\t')
if '--out' in args:
    open(opt('--out', ''), 'w', encoding='utf-8').write('\n'.join('\t'.join(f) for f in fails) + '\n')
print(f'VERDICT: {"PASS" if not fails else "FAIL"} ({len(fails)} fails)')
sys.exit(1 if fails else 0)
