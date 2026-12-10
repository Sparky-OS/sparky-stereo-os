#!/bin/bash
# stereo-output.sh: run by session.sh (STEREO_OUTPUT=1) in its own dbus-run-session, before the login: the person's screen
# saved in its 3D twin the way Display Settings saves it (skill stereo-proof-rig, scripts/login-splash): KWin started
# with KWIN_VIRTUAL_STEREO_MODES=1 offers the virtual output a side by side twin, kscreen-doctor chooses it, and the saved
# output gets "otherStereoFormats", without which KWin does not restore the twin (outputconfigurationstore.cpp,
# canRestoreVirtualMode). KWin composites on the render node here (RENDER_NODE). Env: CASE, W, H, XDG_RUNTIME_DIR, HOME.
set -uo pipefail
KWIN_VIRTUAL_STEREO_MODES=1 env -u LIBGL_ALWAYS_SOFTWARE kwin_wayland --virtual --socket=setup --output-count 1 --width "$W" --height "$H" > "$CASE/stereo-setup-kwin.log" 2>&1 & k=$!
for i in $(seq 100); do [ -S "$XDG_RUNTIME_DIR/setup" ] && break; sleep 0.1; done; sleep 1.5
WAYLAND_DISPLAY=setup kscreen-doctor -j > "$CASE/stereo-setup-outputs.json" 2> /dev/null
mode=$(python3 -I -c 'import json, sys
d = json.load(open(sys.argv[1])); o = d["outputs"][0]; m = [m for m in o["modes"] if m.get("stereo3D") == 1]
print("output.%s.mode.%s" % (o["name"], m[0]["id"]) if m else "")' "$CASE/stereo-setup-outputs.json")
echo "$mode" > "$CASE/stereo-setup-args.txt"
[ -n "$mode" ] && WAYLAND_DISPLAY=setup kscreen-doctor "$mode" > "$CASE/stereo-setup-kd.log" 2>&1; sleep 1.5
WAYLAND_DISPLAY=setup kscreen-doctor -o 2> /dev/null | sed "s/\x1b\[[0-9;]*m//g" | grep -E "Output:|Modes" > "$CASE/stereo-setup-after.txt"
kill -TERM "$k"; wait "$k" 2> /dev/null
rm -f "$XDG_RUNTIME_DIR"/setup "$XDG_RUNTIME_DIR"/setup.lock
python3 -I -c 'import json, sys
p = sys.argv[1]; d = json.load(open(p)); n = 0
for sec in d:
    if sec["name"] == "outputs":
        for o in sec["data"]:
            if o.get("mode", {}).get("flags", 0) & 0x20000:
                o["otherStereoFormats"] = True; n += 1
json.dump(d, open(p, "w"), indent=1); print("3D twins saved:", n)' "$HOME/.config/kwinoutputconfig.json"
