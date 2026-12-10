#!/bin/bash
# outputs-setup.sh: run by session.sh (OUTPUTS=2) in its own dbus-run-session, before the login: KWin's virtual backend
# with two outputs, each in its 3D twin when STEREO_OUTPUT is set (as stereo-output.sh does for one), the second output
# then disabled and the configuration saved the way Display Settings saves it. At the login KWin restores it, so the
# session starts on one screen and a row can add the second one while the session runs (later.sh: kscreen-doctor
# output.NAME.enable), which plasmashell sees as a screen connected (ShellCorona::addOutput).
# Env: CASE, W, H, XDG_RUNTIME_DIR, HOME, STEREO_OUTPUT.
set -uo pipefail
env_stereo=(); [ -n "${STEREO_OUTPUT:-}" ] && env_stereo=(KWIN_VIRTUAL_STEREO_MODES=1)
env -u LIBGL_ALWAYS_SOFTWARE "${env_stereo[@]}" kwin_wayland --virtual --socket=setup --output-count 2 --width "$W" --height "$H" > "$CASE/outputs-setup-kwin.log" 2>&1 & k=$!
for i in $(seq 100); do [ -S "$XDG_RUNTIME_DIR/setup" ] && break; sleep 0.1; done; sleep 1.5
WAYLAND_DISPLAY=setup kscreen-doctor -j > "$CASE/outputs-setup.json" 2> /dev/null
args=$(python3 -I -c 'import json, os, sys
d = json.load(open(sys.argv[1])); out = []
names = [o["name"] for o in sorted(d["outputs"], key=lambda o: o["id"])]
for i, o in enumerate(sorted(d["outputs"], key=lambda o: o["id"])):
    if os.environ.get("STEREO_OUTPUT"):
        m = [m for m in o["modes"] if m.get("stereo3D") == 1]
        if m: out.append("output.%s.mode.%s" % (o["name"], m[0]["id"]))
    out.append("output.%s.position.%d,0" % (o["name"], i * int(os.environ["W"])))
out.append("output.%s.disable" % names[1])
print(" ".join(out))' "$CASE/outputs-setup.json")
echo "$args" > "$CASE/outputs-setup-args.txt"
# shellcheck disable=SC2086
WAYLAND_DISPLAY=setup kscreen-doctor $args > "$CASE/outputs-setup-kd.log" 2>&1; sleep 1.5
WAYLAND_DISPLAY=setup kscreen-doctor -o 2> /dev/null | sed "s/\x1b\[[0-9;]*m//g" | grep -E "Output:|Modes|enabled|disabled" > "$CASE/outputs-setup-after.txt"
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
