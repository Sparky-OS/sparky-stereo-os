#!/bin/sh
# Inside the rig, under dbus-run-session: case.sh OUT NAME
# One fresh Stereo KWin per case (virtual output W x H, the 3D twin modes listed), extended from lane 750a's case.sh.
# Environment: EDID (path of the output's EDID, empty for none), MODE (the mode's name to switch to, as kscreen-doctor
# lists it, empty to stay in 2D), KWINRC (a kwinrc to start with, empty for none), UNION (1: start the probe),
# PLACE (x,y of the probe window's frame), WAIT (seconds after the probe starts).
set -u
out=$1; name=$2
export XDG_RUNTIME_DIR=/tmp/xdg-$(id -u); mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
export XDG_CONFIG_HOME=$HOME/.config; mkdir -p "$XDG_CONFIG_HOME"
[ -n "${KWINRC:-}" ] && cp "$KWINRC" "$XDG_CONFIG_HOME/kwinrc"
export KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_VIRTUAL_STEREO_MODES=1
[ -n "${EDID:-}" ] && export KWIN_VIRTUAL_OUTPUT_EDIDS="$EDID"
kwin_wayland --virtual --socket=sub --width "${W:-1920}" --height "${H:-1080}" >"$out/$name.kwin.log" 2>&1 &
kp=$!
i=0; while [ ! -S "$XDG_RUNTIME_DIR/sub" ] && [ $i -lt 60 ]; do sleep 0.5; i=$((i+1)); done
[ -S "$XDG_RUNTIME_DIR/sub" ] || { echo "kwin did not start"; exit 3; }
export WAYLAND_DISPLAY=sub QT_QPA_PLATFORM=wayland KSCREEN_BACKEND=kwayland
sleep 2
rc=0
kscreen-doctor -j > "$out/$name.outputs-before.json" 2>>"$out/$name.kd.log"
if [ -n "${MODE:-}" ]; then
  id=$(python3 /rig/pickmode.py "$out/$name.outputs-before.json" "$MODE") || { echo "no mode $MODE"; rc=5; }
  [ -n "$id" ] && kscreen-doctor "output.1.mode.$id" >>"$out/$name.kd.log" 2>&1
  sleep 3
fi
# A television's EDID makes KWin start the output above 100 % (1.35 for the 46 inch one); the rows are at SCALE (1).
kscreen-doctor "output.1.scale.${SCALE:-1}" >>"$out/$name.kd.log" 2>&1
sleep 2
kscreen-doctor -j > "$out/$name.outputs.json" 2>>"$out/$name.kd.log"
python3 /rig/pickmode.py --current "$out/$name.outputs.json" > "$out/$name.mode.txt" || rc=6
python3 -c "import json,sys; s=json.load(open(sys.argv[1]))['outputs'][0]['scale']; sys.exit(0 if abs(s-float(sys.argv[2]))<1e-6 else 1)" "$out/$name.outputs.json" "${SCALE:-1}" || { echo "scale is not ${SCALE:-1}"; rc=8; }
python3 /rig/predict.py "$out/$name.outputs.json" "${SUNK:-10}" "${POPPED:-4}" > "$out/$name.predict.json" 2>>"$out/$name.kd.log" || rc=7
if [ "${UNION:-1}" = 1 ]; then
  # SHIM=1: the compositor sends no depth limits, for the probe only (limits-shim.c, preloaded)
  pre=
  if [ "${SHIM:-0}" = 1 ]; then cc -shared -fPIC -o "$XDG_RUNTIME_DIR/limits-shim.so" /rig/limits-shim.c && pre="$XDG_RUNTIME_DIR/limits-shim.so"; fi
  XDG_CURRENT_DESKTOP=KDE QT_QUICK_CONTROLS_STYLE=org.kde.union LIBGL_ALWAYS_SOFTWARE=1 __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json \
    QT_LOGGING_RULES='union.*=true' WAYLAND_DEBUG=client LD_PRELOAD="$pre" \
    /usr/lib/qt6/bin/qml /rig/union-probe.qml >"$out/$name.prog.log" 2>"$out/$name.prog.err" &
  pp=$!
  sleep "${WAIT:-12}"
  px=${PLACE%,*}; py=${PLACE#*,}
  python3 /skill/kwin_script.py "$out/$name.kwin.log" 'var l=workspace.windowList();for(var i=0;i<l.length;i++){if(l[i].caption=="Union depth probe"){var g=l[i].frameGeometry;l[i].frameGeometry={x:'"${px:-200}"',y:'"${py:-120}"',width:g.width,height:g.height};workspace.activeWindow=l[i];}}'
  sleep 4
  python3 /skill/kwin_windows.py "$out/$name.kwin.log" > "$out/$name.windows.json" 2>>"$out/$name.capture.err"
  python3 /skill/capture.py "$out/$name.png" >"$out/$name.capture.json" 2>>"$out/$name.capture.err" || { echo "capture failed"; rc=1; }
  sleep 1
  python3 /skill/capture.py "$out/$name.again.png" >"$out/$name.again.json" 2>>"$out/$name.capture.err" || { echo "second capture failed"; rc=1; }
  kill $pp 2>/dev/null
fi
sleep 1; kill $kp 2>/dev/null; wait 2>/dev/null
grep -E 'kde_stereo_depth_v1|kde_stereo_content_manager_v1@|get_depth' "$out/$name.prog.err" | grep -v -E 'wl_registry' > "$out/$name.depthwire.txt" 2>/dev/null
grep -E 'UL753RECTS|union\.|flat|limits-shim' "$out/$name.prog.err" > "$out/$name.union.txt" 2>/dev/null
rm -f "$out/$name.prog.err.full"; gzip -f "$out/$name.prog.err"
echo "$name rc=$rc"; exit $rc
