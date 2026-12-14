#!/usr/bin/env python3
"""The WebGPU rig (row 820): start nothing; talk to a running browser's Marionette, optionally set dom.webgpu.enabled as
a person does in about:config (Services.prefs.setBoolPref on the user branch), print the preference's state as JSON
(value, whether it is the person's, the default branch's value, the package version), then quit the browser cleanly so
the profile's prefs.js is written. Usage: prefprobe.py read|set-true|set-false"""
import json
import sys

sys.path[:0] = ["/rig-lib", "/rig"]  # marionette.py of skill stereo-proof-rig, mounted by upgrade.sh
from marionette import Marionette  # noqa: E402

mode = sys.argv[1]
m = Marionette(timeout=90)
m.session()
m.cmd("Marionette:SetContext", {"value": "chrome"})
if mode in ("set-true", "set-false"):
    m.cmd("WebDriver:ExecuteScript", {"script": "Services.prefs.setBoolPref('dom.webgpu.enabled', arguments[0]); Services.prefs.savePrefFile(null);",
                                      "args": [mode == "set-true"]})
r = m.cmd("WebDriver:ExecuteScript", {"script": r"""
const p = 'dom.webgpu.enabled';
let d = null; try { d = Services.prefs.getDefaultBranch('').getBoolPref(p); } catch (e) {}
return JSON.stringify({ value: Services.prefs.getBoolPref(p), user: Services.prefs.prefHasUserValue(p), default: d,
  version: Services.appinfo.version, buildID: Services.appinfo.appBuildID });""", "args": []})
print(r.get("value") if isinstance(r, dict) else r, flush=True)
try:
    m.cmd("Marionette:Quit", {"flags": ["eAttemptQuit"]})
except Exception as e:  # the connection closes as the browser quits
    print(json.dumps({"quit": repr(e)[:120]}), file=sys.stderr)
