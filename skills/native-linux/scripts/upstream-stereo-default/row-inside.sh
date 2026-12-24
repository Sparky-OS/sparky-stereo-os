#!/bin/bash
# SPDX-License-Identifier: MIT
# row-inside.sh: one row of the matrix inside its container, as uid 1000, in a fresh HOME and runtime folder.
# Environment: OUT (row folder, writable), CARD (amd | nvidia-zink | nvidia-own), ROUTE (wayland | x11),
# OUTPUT (3d | 2d), PROG (the Bino to run), ARGS (its extra arguments), FILM, WAIT (seconds before the first capture),
# HW (the unpacked sparky-stereo-hardware, for nvidia-zink), RIG (this folder), SKILLS (stereo-proof-rig/scripts).
set -u
ulimit -c 0
export LANG=C.UTF-8 HOME=$(mktemp -d /tmp/home.XXXXXX) XDG_RUNTIME_DIR=$(mktemp -d /tmp/xdg.XXXXXX)
chmod 700 "$XDG_RUNTIME_DIR"
mkdir -p "$HOME/.config"
printf '[Xwayland]\nXwaylandEisNoPrompt=true\n' > "$HOME/.config/kwinrc"
cd "$OUT" || exit 2
log() { printf '%s %s\n' "$(date -u +%H:%M:%S.%N | cut -c1-12)" "$*" >> "$OUT/steps.log"; }
log "start card=$CARD route=$ROUTE output=$OUTPUT prog=$PROG args=$ARGS"

# KWin: never the session's program environment (its own start on the card it is given)
kenv=(KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1)
[ "$OUTPUT" = 3d ] && kenv+=(KWIN_VIRTUAL_STEREO_MODES=1)
env "${kenv[@]}" kwin_wayland --virtual --xwayland --socket=w --width 1920 --height 1080 > "$OUT/kwin.log" 2>&1 &
KPID=$!
for i in $(seq 1 80); do [ -S "$XDG_RUNTIME_DIR/w" ] && break; sleep 0.25; done
export WAYLAND_DISPLAY=w DISPLAY=:0
for i in $(seq 1 80); do [ -S /tmp/.X11-unix/X0 ] && break; sleep 0.25; done
sleep 1
log "kwin up pid=$KPID socket=$([ -S "$XDG_RUNTIME_DIR/w" ] && echo yes || echo no) x0=$([ -S /tmp/.X11-unix/X0 ] && echo yes || echo no)"
kscreen-doctor -o 2>&1 | sed 's/\x1b\[[0-9;]*m//g' > "$OUT/outputs-before.txt"
if [ "$OUTPUT" = 3d ]; then
	# the side-by-side (half) twin of the current mode, as Display Settings offers it
	out=$(sed -n 's/^Output: [0-9]* \([^ ]*\).*/\1/p' "$OUT/outputs-before.txt" | head -1)
	mode=$(tr ' ' '\n' < "$OUT/outputs-before.txt" | grep -E '^[0-9]+:1920x1080@[0-9.]+\*?\(3D-SBS' | head -1 | cut -d: -f1)
	log "3d: output=$out mode=$mode"
	[ -n "$out" ] && [ -n "$mode" ] && kscreen-doctor "output.$out.mode.$mode" >> "$OUT/kscreen-set.txt" 2>&1
	sleep 1.5
	kscreen-doctor -o 2>&1 | sed 's/\x1b\[[0-9;]*m//g' > "$OUT/outputs-after.txt"
fi

# The program's environment
penv=()
case $CARD in
	nvidia-zink)
		printf 'desktop=nvidia\nopengl=zink\n' > "$HOME/opengl-stereo.conf"
		(
			export SPARKY_STEREO_OPENGL_CONF=$HOME/opengl-stereo.conf SPARKY_STEREO_HARDWARE_LIB=$HW/usr/lib/sparky-stereo-hardware \
				SPARKY_STEREO_HARDWARE_SHARE=$HW/usr/share/sparky/sparky-stereo-hardware
			. "$HW/etc/xdg/plasma-workspace/env/sparky-stereo-opengl.sh" 2> "$OUT/session-env.err"
			env | grep -E '^(SPARKY_STEREO_OPENGL|__EGL_VENDOR_LIBRARY_FILENAMES|__GLX_VENDOR_LIBRARY_NAME|MESA_LOADER_DRIVER_OVERRIDE|LIBGL_KOPPER_DISABLE|GL_STEREO_NVIDIA_OPENGL|PATH|XDG_DATA_DIRS)=' | sort
		) > "$OUT/session-env.txt"
		while IFS= read -r line; do penv+=("$line"); done < "$OUT/session-env.txt"
		;;
esac
log "program env: ${penv[*]:-none}"
if [ "$ROUTE" = wayland ]; then
	penv+=(QT_QPA_PLATFORM=wayland)
else
	penv+=(QT_QPA_PLATFORM=xcb)
fi
env "${penv[@]}" glxinfo -B > "$OUT/glxinfo.txt" 2>&1
env "${penv[@]}" eglinfo -B -p wayland > "$OUT/eglinfo-wayland.txt" 2>&1

# The program
if [ "$ROUTE" = wayland ]; then
	( env "${penv[@]}" WAYLAND_DEBUG=client "$PROG" --log-level=info --log-file="$OUT/bino.log" $ARGS "$FILM" 2>&1; echo "exit $?" > "$OUT/bino.exit" ) \
		| grep --line-buffered -E 'kde_stereo|set_content|get_subsurface|wp_viewport|error|Bino:|qt\.|Qt ' > "$OUT/program.err" &
else
	( env "${penv[@]}" "$PROG" --log-level=info --log-file="$OUT/bino.log" $ARGS "$FILM" > "$OUT/program.err" 2>&1; echo "exit $?" > "$OUT/bino.exit" ) &
fi
sleep 0.5
BPID=$(pgrep -n -x bino || true)
log "bino pid=$BPID"
sleep "$WAIT"
alive=no; [ -n "$BPID" ] && kill -0 "$BPID" 2>/dev/null && alive=yes
log "after wait: bino alive=$alive"
for n in 1 2 3; do
	python3 "$SKILLS/capture.py" "$OUT/capture-$n.png" > "$OUT/capture-$n.json" 2> "$OUT/capture-$n.err"
	log "capture $n exit=$?"
	sleep 2
done
python3 "$SKILLS/kwin_windows.py" "$OUT/kwin.log" > "$OUT/windows.json" 2>&1
[ "$ROUTE" = x11 ] && python3 "$SKILLS/x11_props.py" > "$OUT/x11-props.json" 2>&1
if [ -n "$BPID" ] && [ -r "/proc/$BPID/maps" ]; then
	grep -E -o '/[^ ]*(libGL|libEGL|libGLX|libgallium|libnvidia-(egl|glcore|eglcore|glsi)|libQt6Gui|libQt6OpenGL|libvulkan|libstereo)[^ ]*' "/proc/$BPID/maps" | sort -u > "$OUT/maps.txt"
fi
[ -n "$BPID" ] && kill "$BPID" 2>/dev/null
sleep 1
[ -n "$BPID" ] && kill -9 "$BPID" 2>/dev/null
kill "$KPID" 2>/dev/null; sleep 1; kill -9 "$KPID" 2>/dev/null
log "end"
