#!/usr/bin/env python3
# declcheck.py ROWDIR [PID]: the stereo content declarations one client made, counted on the compositor's side from
# wlcount.so's protocol log (ROWDIR/wlcount.log; the client is plasmashell, its pid read from session.log unless given).
# Each declaration (kde_stereo_content_manager_v1.create) is tied to the surface it names, as that surface was when
# declared: a subsurface's child (a layer), or a surface with a window role (xdg_wm_base.get_xdg_surface, the layer
# shell), or neither. An object id the client reuses after wl_surface.destroy starts a new surface record.
# Prints one line per kind and a VERDICT: every declaration on a subsurface's child, at most one per layer surface,
# none on a window's own surface.
import json
import re
import sys

row = sys.argv[1]
pid = sys.argv[2] if len(sys.argv) > 2 else None
if pid is None:
    for line in open(f"{row}/session.log", errors="replace"):
        m = re.search(r"plasmashell up \(pid (\d+)\)", line)
        if m:
            pid = m.group(1)
            break
if pid is None:
    sys.exit("declcheck: no plasmashell pid in session.log")

line_re = re.compile(r"^(\S+) pid (\d+) (\w+)@(\d+)\.(\w+)\((.*)\)\s*$")
records = []  # every surface the client made, in order
alive = {}    # object id -> its current record


def record(oid):
    r = alive.get(oid)
    if r is None:  # made before the log started (or by a request not logged)
        r = {"id": oid, "made": None, "parent": None, "role": None, "decls": 0, "gone": None}
        alive[oid] = r
        records.append(r)
    return r


for line in open(f"{row}/wlcount.log", errors="replace"):
    m = line_re.match(line)
    if not m or m.group(2) != pid:
        continue
    when, _, iface, oid, request, args = m.groups()
    if iface == "wl_compositor" and request == "create_surface":
        new = re.search(r"new (\d+)", args).group(1)
        r = {"id": new, "made": when, "parent": None, "role": None, "decls": 0, "gone": None}
        alive[new] = r
        records.append(r)
    elif iface == "wl_surface" and request == "destroy":
        record(oid)["gone"] = when
        alive.pop(oid, None)
    elif iface == "wl_subcompositor" and request == "get_subsurface":
        child, parent = re.findall(r"wl_surface@(\d+)", args)[:2]
        record(child)["parent"] = parent
    elif iface == "xdg_wm_base" and request == "get_xdg_surface":
        record(re.search(r"wl_surface@(\d+)", args).group(1))["role"] = "xdg"
    elif iface == "zwlr_layer_shell_v1" and request == "get_layer_surface":
        record(re.search(r"wl_surface@(\d+)", args).group(1))["role"] = "layer-shell"
    elif iface == "kde_stereo_content_manager_v1" and request == "create":
        surface = re.search(r"wl_surface@(\d+)", args)
        if surface:
            record(surface.group(1))["decls"] += 1

declared = [r for r in records if r["decls"]]
layers = [r for r in records if r["parent"] is not None]
on_layers = [r for r in declared if r["parent"] is not None]
on_windows = [r for r in declared if r["role"] is not None]
on_other = [r for r in declared if r["parent"] is None and r["role"] is None]
most = max((r["decls"] for r in on_layers), default=0)
undeclared_layers = [r for r in layers if not r["decls"]]
summary = {
    "pid": pid,
    "surfaces": len(records),
    "subsurface_children": len(layers),
    "declarations": sum(r["decls"] for r in declared),
    "declared_subsurface_children": len(on_layers),
    "most_declarations_on_one_layer": most,
    "subsurface_children_never_declared": len(undeclared_layers),
    "declared_window_surfaces": len(on_windows),
    "declared_other_surfaces": len(on_other),
}
print(json.dumps(summary))
for r in on_windows + on_other:
    print("declared outside a layer:", json.dumps(r))
ok = not on_windows and not on_other and most <= 1
print("VERDICT", "PASS" if ok else "FAIL",
      f"{len(on_layers)} layers declared once each, none on a window's own surface" if ok else "a declaration outside a layer or twice on one")
sys.exit(0 if ok else 1)
