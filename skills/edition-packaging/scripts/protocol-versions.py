#!/usr/bin/env python3
"""What each version number of a Wayland protocol means, ours against upstream's.

Run with python3 -I.  For each XML file and each interface, every request,
event and enum entry is listed with its "since" (the interface's first
version when absent).  Two trees are compared: entries one tree has and the
other lacks are printed per (interface, version), so a version number both
trees use for different things shows as a collision.  Enum values are
compared too: the same value under two names is a collision even when the
versions differ.

Usage: protocol-versions.py OURS_DIR UPSTREAM_DIR FILE.xml... > out.tsv
       protocol-versions.py --opcodes OURS_DIR UPSTREAM_DIR FILE.xml... > out.tsv
       (each message whose opcode names a different message in the two trees)
(OURS_DIR and UPSTREAM_DIR hold src/protocols/FILE.xml; get an upstream tag's
files with `git archive TAG src/protocols | tar -x -C DIR`.)
"""

import os
import sys
import xml.etree.ElementTree as ET


def entries(path):
    root = ET.parse(path).getroot()
    out = {}
    for iface in root.findall("interface"):
        name = iface.get("name")
        top = int(iface.get("version", "1"))
        items = []
        for kind in ("request", "event"):
            for el in iface.findall(kind):
                items.append((int(el.get("since", "1")), f"{kind} {el.get('name')}", ""))
        for en in iface.findall("enum"):
            esince = int(en.get("since", "1"))
            for e in en.findall("entry"):
                items.append((int(e.get("since", str(esince))), f"enum {en.get('name')}.{e.get('name')}", e.get("value", "")))
        out[name] = (top, items)
    return out


def main():
    if sys.argv[1] == "--opcodes":
        opcode_report(sys.argv[2], sys.argv[3], sys.argv[4:])
        return
    ours_dir, up_dir, files = sys.argv[1], sys.argv[2], sys.argv[3:]
    print("file\tinterface\tversion\tside\titem\tvalue")
    for f in files:
        o = entries(os.path.join(ours_dir, "src/protocols", f))
        u = entries(os.path.join(up_dir, "src/protocols", f))
        for iface in sorted(set(o) | set(u)):
            otop, oitems = o.get(iface, (0, []))
            utop, uitems = u.get(iface, (0, []))
            print(f"{f}\t{iface}\ttop\tours\tinterface version\t{otop}")
            print(f"{f}\t{iface}\ttop\tupstream\tinterface version\t{utop}")
            okeys = {(n, v) for _, n, v in oitems}
            ukeys = {(n, v) for _, n, v in uitems}
            for since, n, v in sorted(oitems):
                if (n, v) not in ukeys:
                    print(f"{f}\t{iface}\t{since}\tours only\t{n}\t{v}")
            for since, n, v in sorted(uitems):
                if (n, v) not in okeys:
                    print(f"{f}\t{iface}\t{since}\tupstream only\t{n}\t{v}")
            # the same enum value under different names
            ov = {}
            for _, n, v in oitems:
                if n.startswith("enum ") and v:
                    ov.setdefault((n.split(".")[0], v), set()).add(n)
            for _, n, v in uitems:
                if n.startswith("enum ") and v:
                    names = ov.get((n.split(".")[0], v), set())
                    if names and n not in names:
                        print(f"{f}\t{iface}\tvalue\tCOLLISION\t{n} (upstream) = {', '.join(sorted(names))} (ours)\t{v}")


def opcodes(path):
    """Requests and events in XML order: the order is the opcode."""
    root = ET.parse(path).getroot()
    res = {}
    for iface in root.findall("interface"):
        for kind in ("request", "event"):
            res[(iface.get("name"), kind)] = [(i, el.get("name"), el.get("since", "1"),
                                               ",".join(a.get("type") for a in el.findall("arg")))
                                              for i, el in enumerate(iface.findall(kind))]
    return res


def opcode_report(ours_dir, up_dir, files):
    """Print each opcode where the two trees name a different message."""
    print("file\tinterface\tkind\topcode\tours (since; arg types)\tupstream (since; arg types)")
    for f in files:
        o = opcodes(os.path.join(ours_dir, "src/protocols", f))
        u = opcodes(os.path.join(up_dir, "src/protocols", f))
        for key in sorted(set(o) | set(u)):
            ol, ul = o.get(key, []), u.get(key, [])
            for i in range(max(len(ol), len(ul))):
                a = ol[i] if i < len(ol) else None
                b = ul[i] if i < len(ul) else None
                if a and b and a[1] == b[1]:
                    continue
                fa = f"{a[1]} (since {a[2]}; {a[3]})" if a else "-"
                fb = f"{b[1]} (since {b[2]}; {b[3]})" if b else "-"
                print(f"{f}\t{key[0]}\t{key[1]}\t{i}\t{fa}\t{fb}")


if __name__ == "__main__":
    main()
