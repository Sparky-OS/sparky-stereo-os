#!/usr/bin/python3
"""stage-closure.py STAGE: a stage is source closures. For every *+lc1.dsc in STAGE: every file it names is there with
its sum; its *_ARCH.buildinfo and *_ARCH.changes are there and every file they name is there with its sum; its
*.sparky-build.json is there and every package it lists is there with its sum; every .deb in the stage is named by one
build record. Then SHA256SUMS (made with `sha256sum`, paths relative to STAGE, subfolders included) agrees with every
file but itself and `.keep`. Prints one line per source and per fault; exit 1 on any fault."""
import glob
import hashlib
import json
import os
import re
import sys

stage = sys.argv[1]
faults = []


def sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def named(path):
    text = open(path, encoding="utf8").read()
    block = re.search(r"^Checksums-Sha256:\n((?: .*\n?)+)", text, re.M)
    if not block:
        faults.append(f"{os.path.basename(path)}: no Checksums-Sha256")
        return []
    return [line.split() for line in block.group(1).splitlines() if line.strip()]


def check_list(owner, entries):
    for digest, _size, name in entries:
        p = os.path.join(stage, name)
        if not os.path.exists(p):
            faults.append(f"{owner}: {name} missing")
        elif sha(p) != digest:
            faults.append(f"{owner}: {name} sum differs")


recorded = set()
for dsc in sorted(glob.glob(os.path.join(stage, "*+lc1.dsc"))):
    base = os.path.basename(dsc)[:-len(".dsc")]
    check_list(os.path.basename(dsc), named(dsc))
    pieces = {}
    for kind in ("buildinfo", "changes", "sparky-build.json"):
        found = glob.glob(os.path.join(stage, f"{base}_*.{kind}"))
        pieces[kind] = found
        if not found:
            faults.append(f"{base}: no .{kind}")
    for kind in ("buildinfo", "changes"):
        for p in pieces[kind]:
            check_list(os.path.basename(p), named(p))
    for p in pieces["sparky-build.json"]:
        record = json.load(open(p))
        for deb in record.get("debs", []):
            name = deb.get("file") or deb.get("name")
            recorded.add(name)
            check_list(os.path.basename(p), [(deb.get("sha256"), 0, name)])
    print(f"{base}: dsc, {len(pieces['buildinfo'])} buildinfo, {len(pieces['changes'])} changes, "
          f"{len(pieces['sparky-build.json'])} record")
for deb in sorted(glob.glob(os.path.join(stage, "*.deb"))):
    if os.path.basename(deb) not in recorded:
        faults.append(f"{os.path.basename(deb)}: in no build record")
sums = os.path.join(stage, "SHA256SUMS")
listed = {}
for line in open(sums, encoding="utf8"):
    digest, name = line.rstrip("\n").split(None, 1)
    listed[name.lstrip("*").removeprefix("./")] = digest
on_disk = set()
for root, _dirs, files in os.walk(stage):
    for f in files:
        rel = os.path.relpath(os.path.join(root, f), stage)
        if rel not in ("SHA256SUMS", ".keep"):
            on_disk.add(rel)
for rel in sorted(on_disk - set(listed)):
    faults.append(f"SHA256SUMS: {rel} not listed")
for rel in sorted(set(listed) - on_disk):
    faults.append(f"SHA256SUMS: {rel} listed, not on disk")
for rel in sorted(on_disk & set(listed)):
    if sha(os.path.join(stage, rel)) != listed[rel]:
        faults.append(f"SHA256SUMS: {rel} differs")
print(f"SHA256SUMS: {len(listed)} files listed")
for f in faults:
    print("FAULT", f)
print("faults:", len(faults))
sys.exit(1 if faults else 0)
