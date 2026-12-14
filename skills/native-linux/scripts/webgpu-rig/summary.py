#!/usr/bin/env python3
"""Row 820: one line per row from ROWDIR/results.jsonl and ROWDIR/support.json, and the console lines about WebGPU in
browser.log. Usage: summary.py ROWDIR..."""
import json
import sys
from pathlib import Path


def short(a):
    if not a:
        return a
    i = a.get("info", {})
    return {"vendor": i.get("vendor"), "arch": i.get("architecture"), "desc": i.get("description"), "fallback": i.get("isFallbackAdapter"),
            "features": len(a.get("features", [])), "limits": len(a.get("limits", {}))}


for d in map(Path, sys.argv[1:]):
    res = {}
    if (d / "results.jsonl").exists():
        for line in (d / "results.jsonl").read_text().splitlines():
            x = json.loads(line)
            res[x["k"]] = x["v"]
    sup = json.loads((d / "support.json").read_text()) if (d / "support.json").exists() else {}
    out = {"row": d.name, "navigator.gpu": (res.get("env") or {}).get("gpuType")}
    if "adapter" in res:
        out["adapter"] = short(res["adapter"]) if res["adapter"] and res["adapter"].get("info") else res["adapter"]
    for k in ("device", "triangle", "drawImage", "compute", "lost", "errors", "wasm", "fallbackAdapter"):
        if k in res:
            v = res[k]
            if k == "triangle":
                v = {x: v.get(x) for x in ("pass", "format", "centre", "corner", "redPixels", "bluePixels")}
            if k == "compute":
                v = {x: v.get(x) for x in ("pass", "wrong", "sum", "ms")}
            if k == "fallbackAdapter":
                v = short(v)
            out[k] = v
    out["done"] = res.get("done")
    f = [x for x in sup.get("featureLogWebGPU", []) if x.get("name") == "WEBGPU"]
    out["WEBGPU feature"] = f[0] if f else None
    out["gfxInfo"] = sup.get("gfxInfoWebGPU")
    out["prefs"] = {k: (v.get("value"), "user" if v.get("user") else "default", v.get("default")) for k, v in (sup.get("prefs") or {}).items()}
    out["about:support default"] = sup.get("webgpuDefaultAdapter")
    out["driver"] = [sup.get("driverVendor"), sup.get("driverVersion"), sup.get("adapterDescription")]
    if (d / "browser.log").exists():
        out["console"] = sorted({l.strip()[:200] for l in (d / "browser.log").read_text(errors="replace").splitlines() if "WebGPU" in l or "webgpu" in l.lower()})[:8]
    print(json.dumps(out, indent=1))
