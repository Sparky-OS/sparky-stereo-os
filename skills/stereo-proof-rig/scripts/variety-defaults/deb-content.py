#!/usr/bin/python3
"""deb-content.py A.deb B.deb: compare two packages entry by entry (type, mode, owner, size, content hash) and their
control fields except Version and Installed-Size; prints only the differences, exit 1 when there are any."""
import hashlib, io, subprocess, sys, tarfile

def entries(deb, opt):
    data = subprocess.check_output(["dpkg-deb", opt, deb])
    with tarfile.open(fileobj=io.BytesIO(data)) as t:
        return {m.name: (m.type, oct(m.mode), m.uname, m.gname, m.size,
                         hashlib.sha256(t.extractfile(m).read()).hexdigest()[:16] if m.isfile() else m.linkname)
                for m in t}

def fields(deb):
    out = subprocess.check_output(["dpkg-deb", "-f", deb], text=True)
    return {l.split(":", 1)[0]: l.split(":", 1)[1].strip() for l in out.splitlines() if l and not l[0].isspace() and ":" in l}

a, b = sys.argv[1], sys.argv[2]
diff = 0
for opt in ("--fsys-tarfile",):
    ea, eb = entries(a, opt), entries(b, opt)
    for name in sorted(set(ea) | set(eb)):
        if ea.get(name) != eb.get(name):
            diff += 1
            print("data", name, ea.get(name), "->", eb.get(name))
fa, fb = fields(a), fields(b)
for k in sorted(set(fa) | set(fb)):
    if k in ("Version", "Installed-Size"):
        continue
    if fa.get(k) != fb.get(k):
        diff += 1
        print("control", k, fa.get(k), "->", fb.get(k))
print("differences:", diff)
sys.exit(1 if diff else 0)
