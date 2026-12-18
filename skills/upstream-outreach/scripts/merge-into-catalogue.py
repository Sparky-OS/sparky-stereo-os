#!/usr/bin/env python3
"""merge-into-catalogue.py [--root DIR] LOCALIZABLE.xcstrings INFOPLIST.xcstrings [--check]
Writes the reviewed languages (reviewed/out/LANG) into the app's two string catalogues, in place, in the form each file is written in today.
The ids are those of input/parts: a plain text's key is its English ("en"), a plural text's key is its "key", and the last
plain id is the camera sentence of InfoPlist.xcstrings. A plural entry copies the reviewed language's structure (pt-BR) with
the language's own plural categories. Nothing else in the catalogues changes: --check proves it by writing nothing and
comparing every other localization, key and comment before and after in memory. The last line is the verdict."""
import copy, glob, json, os, sys
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))          # reviewed/
LANE = os.path.dirname(HERE)
if '--root' in sys.argv:
    i = sys.argv.index('--root'); HERE = os.path.join(sys.argv[i + 1], 'reviewed'); LANE = sys.argv[i + 1]; del sys.argv[i:i + 2]
LANGS = ['es', 'fr', 'de', 'pl', 'ja', 'ko', 'zh-Hans', 'zh-Hant']
REVIEWED = 'pt-BR'
FORMS = [dict(kw=dict(indent=2), tail=''), dict(kw=dict(indent=2), tail='\n'),
         dict(kw=dict(indent=2, separators=(',', ' : ')), tail=''), dict(kw=dict(indent=2, separators=(',', ' : ')), tail='\n')]
def dump(obj, form):
    return json.dumps(obj, ensure_ascii=False, **form['kw']) + form['tail']
def form_of(path, obj):
    """The form the file is written in today (the branch's own writer, or Xcode's "key" : value), so the merge changes texts only."""
    text = open(path, encoding='utf-8').read()
    return next((f for f in FORMS if dump(obj, f) == text), None)
def unit(value):
    return {'stringUnit': {'state': 'translated', 'value': value}}
loc_path, info_path = sys.argv[1], sys.argv[2]
check_only = '--check' in sys.argv
cat, info = json.load(open(loc_path, encoding='utf-8')), json.load(open(info_path, encoding='utf-8'))
forms_of = {}
for path, obj in ((loc_path, cat), (info_path, info)):
    forms_of[path] = form_of(path, obj)
    if forms_of[path] is None:
        sys.exit(f'{path}: none of the known forms writes this file back byte for byte; nothing written\nVERDICT: FAIL')
before = (copy.deepcopy(cat), copy.deepcopy(info))
plain, plural = {}, {}
for f in sorted(glob.glob(os.path.join(LANE, 'input', 'parts', 'part-*.json'))):
    for e in json.load(open(f, encoding='utf-8')):
        plain[str(e['id'])] = e['en']
for e in json.load(open(os.path.join(LANE, 'input', 'parts', 'plurals.json'), encoding='utf-8')):
    plural[str(e['id'])] = e['key']
camera_id = str(max(map(int, plain)))
camera_key = next(k for k, e in info['strings'].items() if REVIEWED in (e.get('localizations') or {}))
written = 0
for lang in LANGS:
    texts = {}
    for f in sorted(glob.glob(os.path.join(HERE, 'out', lang, 'part-*.json'))):
        texts.update(json.load(open(f, encoding='utf-8')))
    forms = json.load(open(os.path.join(HERE, 'out', lang, 'plurals.json'), encoding='utf-8'))
    missing = (set(plain) - set(texts)) | (set(plural) - set(forms))
    if missing:
        sys.exit(f'{lang}: ids without a text: {sorted(missing, key=int)[:10]}; nothing written\nVERDICT: FAIL')
    for i, key in plain.items():
        target = info['strings'][camera_key] if i == camera_id else cat['strings'][key]
        target.setdefault('localizations', {})[lang] = unit(texts[i]); written += 1
    for i, key in plural.items():
        entry = copy.deepcopy(cat['strings'][key]['localizations'][REVIEWED])
        entry['stringUnit'] = {'state': 'translated', 'value': forms[i]['text']}
        sub = entry['substitutions']['n']
        sub['variations']['plural'] = {c: unit(v) for c, v in forms[i]['forms'].items()}
        cat['strings'][key]['localizations'][lang] = entry; written += 1
def others(obj):
    return {k: {'c': e.get('comment'), 'x': e.get('extractionState'),
                'l': {l: v for l, v in (e.get('localizations') or {}).items() if l not in LANGS}} for k, e in obj['strings'].items()}
same = others(cat) == others(before[0]) and others(info) == others(before[1]) and list(cat['strings']) == list(before[0]['strings'])
if not same:
    sys.exit('something outside the eight languages would change; nothing written\nVERDICT: FAIL')
if not check_only:
    open(loc_path, 'w', encoding='utf-8').write(dump(cat, forms_of[loc_path])); open(info_path, 'w', encoding='utf-8').write(dump(info, forms_of[info_path]))
print(f"{written} texts in {len(LANGS)} languages {'would be ' if check_only else ''}written; keys, comments and the other languages unchanged")
print('VERDICT: PASS')
