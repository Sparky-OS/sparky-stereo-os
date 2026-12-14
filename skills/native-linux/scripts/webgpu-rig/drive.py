#!/usr/bin/env python3
"""The WebGPU rig's driver, run inside the session: opens URL in the browser through Marionette, waits for the page's "done"
line in OUT/results.jsonl, clicks CLICK (a CSS selector) with WebDriver pointer actions when set and waits for XRFRAMES
WebXR frames, then writes OUT/support.json (what about:support shows for WebGPU, the WEBGPU feature's status and log,
the two preferences with their default and user values), OUT/result.json (the page's data- attributes) and a
ScreenShot2 capture OUT/screen.png (both eyes side by side on a 3D output). Env: URL, OUT, WAIT, CLICK, XRFRAMES, NOSHOT."""
import json
import os
import sys
import time
from pathlib import Path

sys.path[:0] = ["/rig-lib", "/rig"]  # capture.py and marionette.py of skill stereo-proof-rig, mounted by run-row.sh
from marionette import Marionette  # noqa: E402

OUT = Path(os.environ["OUT"])
URL = os.environ["URL"]
WAIT = float(os.environ.get("WAIT", "90"))


def lines():
    p = OUT / "results.jsonl"
    return [json.loads(x) for x in p.read_text().splitlines()] if p.exists() else []


SUPPORT = r"""
const done = arguments[arguments.length - 1];
(async () => {
  const { Troubleshoot } = ChromeUtils.importESModule("resource://gre/modules/Troubleshoot.sys.mjs");
  const snap = await Troubleshoot.snapshot();
  const g = snap.graphics || {};
  const keep = {};
  for (const k of ["webgpuDefaultAdapter", "webgpuFallbackAdapter", "adapterDescription", "adapterVendorID", "adapterDeviceID",
                   "driverVendor", "driverVersion", "windowProtocol", "compositor", "windowLayerManagerType", "failures", "numTotalWindows",
                   "webgl2Renderer", "webgl2Version", "webgl1Renderer"])
    if (k in g) keep[k] = g[k];
  const fl = g.featureLog || {};
  keep.featureLogWebGPU = (fl.features || []).filter(f => /WEBGPU/.test(f.name));
  keep.fallbacks = fl.fallbacks || [];
  const gi = Cc["@mozilla.org/gfx/info;1"].getService(Ci.nsIGfxInfo);
  // The feature numbers are a C++-only enum (Ci.nsIGfxInfo.FEATURE_WEBGPU is undefined in script): ask by name.
  const fid = {};
  let st = null;
  try { st = gi.getFeatureStatusStr("WEBGPU", fid); } catch (e) { st = String(e); }
  keep.gfxInfoWebGPU = { status: st, failureId: fid.value };
  const prefs = {};
  const dflt = Services.prefs.getDefaultBranch("");
  for (const p of ["dom.webgpu.enabled", "gfx.webgpu.ignore-blocklist", "gfx.webgpu.force-enabled"]) {
    const r = { type: Services.prefs.getPrefType(p), user: Services.prefs.prefHasUserValue(p), locked: Services.prefs.prefIsLocked(p) };
    try { r.value = Services.prefs.getBoolPref(p); } catch (e) { r.value = null; }
    try { r.default = dflt.getBoolPref(p); } catch (e) { r.default = null; }
    prefs[p] = r;
  }
  keep.prefs = prefs;
  keep.appVersion = Services.appinfo.version;
  keep.buildID = Services.appinfo.appBuildID;
  done(JSON.stringify(keep));
})().catch(e => done(JSON.stringify({ error: String(e) })));
"""


def main():
    m = Marionette(timeout=120)
    m.session()
    m.cmd("WebDriver:SetTimeouts", {"script": 120000, "pageLoad": 60000})
    m.navigate(URL)
    t0 = time.time()
    while time.time() - t0 < WAIT and not any(x.get("k") == "done" for x in lines()):
        time.sleep(0.5)
    (OUT / "waited.txt").write_text("%.1f s, done=%s\n" % (time.time() - t0, any(x.get("k") == "done" for x in lines())))
    click = os.environ.get("CLICK")
    if click:
        m.cmd("Marionette:SetContext", {"value": "content"})
        el = m.cmd("WebDriver:FindElement", {"using": "css selector", "value": click})["value"]
        key = [k for k in el if k.startswith("element-")][0]
        m.cmd("WebDriver:PerformActions", {"actions": [{"type": "pointer", "id": "mouse", "parameters": {"pointerType": "mouse"},
              "actions": [{"type": "pointerMove", "origin": {key: el[key]}, "x": 0, "y": 0},
                          {"type": "pointerDown", "button": 0}, {"type": "pointerUp", "button": 0}]}]})
        want = int(os.environ.get("XRFRAMES", "60"))
        t1 = time.time()
        while time.time() - t1 < 60:
            n = m.js("return Number(document.documentElement.dataset.xrframes || 0);")
            if n >= want:
                break
            time.sleep(0.5)
        time.sleep(2)
    if os.environ.get("RESULTJS"):
        data = m.js("return JSON.stringify(Object.assign({}, document.documentElement.dataset));")
        (OUT / "result.json").write_text(json.dumps({"xr": json.loads(data), "case": os.environ.get("ROW", "")}, indent=1))
    m.cmd("Marionette:SetContext", {"value": "chrome"})
    r = m.cmd("WebDriver:ExecuteAsyncScript", {"script": SUPPORT, "args": []})
    sup = r.get("value") if isinstance(r, dict) else r
    (OUT / "support.json").write_text(json.dumps(json.loads(sup), indent=1))
    if not os.environ.get("NOSHOT"):
        try:
            from capture import capture
            from PIL import Image
            info, px = capture("CaptureActiveScreen")
            Image.fromarray(px, "RGB").save(OUT / "screen.png")
            (OUT / "screen.json").write_text(json.dumps({k: (v if isinstance(v, (int, float, str, bool)) else str(v)) for k, v in info.items()}))
        except Exception as e:  # a capture that fails is said in the row, never hidden
            (OUT / "screen-error.txt").write_text(repr(e) + "\n")


main()
