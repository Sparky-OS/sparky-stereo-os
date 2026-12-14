#!/bin/bash
# The WebGPU rig (row 820): one fresh session in a fresh container (as uid 1000): Stereo KWin on a 1920x1080 virtual output (in its side by
# side 3D twin when STEREO=1, the way skill stereo-proof-rig's scripts/variety-defaults/stereo-output.sh saves it), the
# page server on 127.0.0.1:8820, the browser in --kiosk under Marionette, rig/drive.py, then everything stopped.
# Env: ROW, PAGE, PREFS (user_pref lines for the test profile), STEREO, GLENV (zink: the session environment of an
# NVIDIA desktop, sparky-stereo-hardware's sparky-stereo-opengl.sh), HEADLESS=1 (no KWin, the browser headless).
set -uo pipefail
export HOME=/tmp/home XDG_RUNTIME_DIR=/tmp/xdg OUT=/out
mkdir -p "$HOME/.config" "$XDG_RUNTIME_DIR" && chmod 700 "$XDG_RUNTIME_DIR"
cd "$OUT" || exit 1
{ echo "row ${ROW:-}"; date -u --iso-8601=seconds; id; ls -l /dev/dri 2>&1; ls /usr/share/vulkan/icd.d /etc/vulkan/icd.d 2>&1; ls /usr/share/glvnd/egl_vendor.d 2>&1; } > env.txt
python3 -I /rig/make-wasm.py /tmp/home > /dev/null 2>&1 || true
mkdir -p /tmp/page && cp /rig/page/* /tmp/page/ && cp /tmp/home/*.wasm /tmp/page/ 2>/dev/null
[ -d /rig-extra ] && cp /rig-extra/*.html /tmp/page/ 2>/dev/null
python3 -I /rig/server.py /tmp/page "$OUT" 8820 > server.log 2>&1 &
srv=$!
W=1920 H=1080
kw=
if [ "${HEADLESS:-0}" != 1 ]; then
    if [ "${STEREO:-0}" = 1 ]; then
        # The skill's other documented route (stereo-two-cameras, webgl-control-on-a-gpu-and-without.md, step 3): KWin
        # writes kwinoutputconfig.json once, then the output gets anaglyph and otherStereoFormats and its mode the 3D flags
        # 0x20000 | 0x200 with bit 0 cleared, and KWin restores that twin at its next start. (kscreen-doctor, a Qt
        # client, needs Qt's Wayland shell plugin, which this image does not carry.)
        KWIN_VIRTUAL_STEREO_MODES=1 kwin_wayland --virtual --socket=setup --output-count 1 --width $W --height $H > stereo-setup-kwin.log 2>&1 & k=$!
        for i in $(seq 100); do [ -S "$XDG_RUNTIME_DIR/setup" ] && break; sleep 0.1; done; sleep 2
        kill -TERM "$k"; wait "$k" 2> /dev/null
        rm -f "$XDG_RUNTIME_DIR"/setup "$XDG_RUNTIME_DIR"/setup.lock
        cp "$HOME/.config/kwinoutputconfig.json" kwinoutputconfig-before.json 2> /dev/null
        python3 -I -c 'import json, sys
p = sys.argv[1]; d = json.load(open(p)); n = 0
for sec in d:
    if sec["name"] == "outputs":
        for o in sec["data"]:
            o["anaglyph"] = True; o["otherStereoFormats"] = True
            m = o.setdefault("mode", {}); m["flags"] = (m.get("flags", 0) | 0x20000 | 0x200) & ~1; n += 1
json.dump(d, open(p, "w"), indent=1); print("3D twins saved:", n)' "$HOME/.config/kwinoutputconfig.json" > stereo-setup-saved.txt 2>&1
        cp "$HOME/.config/kwinoutputconfig.json" kwinoutputconfig-after.json 2> /dev/null
    fi
    KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_VIRTUAL_STEREO_MODES=${STEREO:-0} \
        kwin_wayland --virtual --socket=wg --width $W --height $H > kwin.log 2>&1 &
    kw=$!
    for i in $(seq 150); do [ -S "$XDG_RUNTIME_DIR/wg" ] && break; sleep 0.1; done; sleep 1
fi
P=/tmp/home/profile
mkdir -p "$P"
{
    echo 'user_pref("devtools.console.stdout.content", true);'
    echo 'user_pref("browser.aboutwelcome.enabled", false);'
    echo 'user_pref("browser.startup.homepage_override.mstone", "ignore");'
    echo 'user_pref("browser.shell.checkDefaultBrowser", false);'
    printf '%b\n' "${PREFS:-}"
} > "$P/user.js"
cp "$P/user.js" user.js.txt
benv=(MOZ_ENABLE_WAYLAND=1 WAYLAND_DISPLAY=wg)
if [ "${GLENV:-}" = zink ]; then
    v=/usr/share/glvnd/egl_vendor.d
    benv+=(SPARKY_STEREO_OPENGL=zink GL_STEREO_NVIDIA_OPENGL=zink "__EGL_VENDOR_LIBRARY_FILENAMES=$v/50_mesa.json:$v/10_nvidia.json"
        __GLX_VENDOR_LIBRARY_NAME=mesa MESA_LOADER_DRIVER_OVERRIDE=zink LIBGL_KOPPER_DISABLE=1)
fi
bargs=(--marionette -remote-allow-system-access --profile "$P" --no-remote --new-instance --kiosk about:blank)
[ "${HEADLESS:-0}" = 1 ] && { benv=(MOZ_HEADLESS=1); bargs=(--headless "${bargs[@]}"); }
printf '%s\n' "${benv[@]}" > browser-env.txt
env "${benv[@]}" WAYLAND_DEBUG="${WAYLAND_DEBUG_BROWSER:-}" sparky-stereo-browser "${bargs[@]}" > browser.log 2>&1 &
br=$!
URL="http://127.0.0.1:8820/${PAGE:-webgpu.html}" timeout 400 python3 -I /rig/drive.py > drive.log 2>&1
echo "drive exit $?" >> drive.log
kill -TERM "$br" 2> /dev/null; sleep 3; kill -KILL "$br" 2> /dev/null; wait "$br" 2> /dev/null
[ -n "$kw" ] && { kill -TERM "$kw"; wait "$kw" 2> /dev/null; }
kill "$srv" 2> /dev/null
date -u --iso-8601=seconds >> env.txt
