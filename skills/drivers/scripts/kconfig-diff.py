#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""kconfig-diff.py OLD NEW (skill drivers, references/kernel-next-rc-branch.md): two kernel configurations; options new in NEW (with their value), gone from NEW, and changed, as TSV lines
kind<TAB>option<TAB>old<TAB>new. 'is not set' counts as the value n."""
import re, sys


def read(path):
    out = {}
    for line in open(path, encoding='utf-8'):
        m = re.match(r'^(CONFIG_\w+)=(.*)$', line)
        if m:
            out[m[1]] = m[2]
            continue
        m = re.match(r'^# (CONFIG_\w+) is not set$', line)
        if m:
            out[m[1]] = 'n'
    return out


old, new = read(sys.argv[1]), read(sys.argv[2])
skip = re.compile(r'^CONFIG_(CC_VERSION_TEXT|GCC_VERSION|RUSTC_VERSION|RUSTC_LLVM_VERSION|BINDGEN_VERSION_TEXT|LD_VERSION|AS_VERSION|'
                  r'CLANG_VERSION|LLD_VERSION|PAHOLE_VERSION|RUSTC_VERSION_TEXT|CC_IS_GCC|GCC_ASM_GOTO_OUTPUT_BROKEN)$')
for k in sorted(set(new) - set(old)):
    print(f'new\t{k}\t-\t{new[k]}')
for k in sorted(set(old) - set(new)):
    print(f'gone\t{k}\t{old[k]}\t-')
for k in sorted(set(old) & set(new)):
    if old[k] != new[k] and not skip.match(k):
        print(f'changed\t{k}\t{old[k]}\t{new[k]}')
