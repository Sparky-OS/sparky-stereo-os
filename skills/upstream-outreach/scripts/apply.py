#!/usr/bin/env python3
"""apply.py [--root DIR] LANG FIXES.json [FIXES2.json ...]: writes the fixes into DIR/reviewed/out/LANG (the translator's out/ stays as
handed back) and appends each change to DIR/review/applied-LANG.tsv (id, before, after, source). A fix file maps an id to the new text
(a plural id to {"text", "forms"})."""
import json, glob, os, sys
argv = sys.argv[1:]
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if argv[:1] == ['--root']:
    HERE = argv[1]; argv = argv[2:]
lang = argv[0]
base = os.path.join(HERE, 'reviewed', 'out', lang)
parts = {f: json.load(open(f)) for f in sorted(glob.glob(os.path.join(base, 'part-*.json')))}
pl_path = os.path.join(base, 'plurals.json'); plur = json.load(open(pl_path))
log = open(os.path.join(HERE, 'review', f'applied-{lang}.tsv'), 'a')
n = 0
for fx in argv[1:]:
    for i, new in json.load(open(fx)).items():
        hit = False
        if i in plur:
            assert isinstance(new, dict), (i, 'plural id needs text and forms')
            old = plur[i]; plur[i] = new; hit = True
        else:
            assert isinstance(new, str), (i, 'plain id needs a string')
            for f, d in parts.items():
                if i in d:
                    old = d[i]; d[i] = new; hit = True
        assert hit, ('unknown id', i)
        if old != new:
            n += 1
            log.write(f"{i}\t{json.dumps(old, ensure_ascii=False)}\t{json.dumps(new, ensure_ascii=False)}\t{os.path.basename(fx)}\n")
for f, d in parts.items():
    json.dump(d, open(f, 'w'), ensure_ascii=False, indent=1); open(f, 'a').write('\n')
json.dump(plur, open(pl_path, 'w'), ensure_ascii=False, indent=1); open(pl_path, 'a').write('\n')
print(lang, n, 'texts changed')
