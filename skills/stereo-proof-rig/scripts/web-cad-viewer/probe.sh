#!/bin/bash
# probe.sh: the login rig's DESKTOP_PROBE for a web viewer row (first written for row 1207). Takes plasmashell's environment (as every program a person
# starts from the panel has it), builds the fake input client, starts a PipeWire of the container's own with a null
# sink when SOUND=1 (the volume applet then has a device), the system monitor's ksystemstats when WIDGETS=1, and runs drive.py with the row's STEPS file.
set -u
pid=""
for i in $(seq 60); do pid=$(pgrep -u "$(id -u)" -x plasmashell | head -1); [ -n "$pid" ] && break; sleep 0.5; done
if [ -n "$pid" ]; then
	while IFS= read -r -d '' kv; do
		case "$kv" in
			CASE=*|HOME=*|XDG_RUNTIME_DIR=*|STEPS=*|SOUND=*|WIDGETS=*|BROWSER=*|ROW_MOZ_LOG=*|PROXY_HOST=*) ;;
			*=*) export "$kv" ;;
		esac
	done < /proc/$pid/environ
	echo "plasmashell $pid environment taken" > "$CASE/probe-env.txt"
	env | grep -E '^(WAYLAND_DISPLAY|DISPLAY|XDG_CURRENT_DESKTOP|KDE_FULL_SESSION|XDG_CONFIG_DIRS|QT_QPA_PLATFORM)=' >> "$CASE/probe-env.txt"
else
	echo "no plasmashell found" > "$CASE/probe-env.txt"
fi
mkdir -p "$CASE/bin"
sh /rig-scripts/build-fakeinput.sh "$CASE/bin" > "$CASE/bin/build.log" 2>&1 || echo "fakeinput build failed" >> "$CASE/probe-env.txt"
if [ "${SOUND:-0}" = 1 ]; then
	export PIPEWIRE_RUNTIME_DIR=$XDG_RUNTIME_DIR PULSE_RUNTIME_PATH=$XDG_RUNTIME_DIR/pulse
	pipewire > "$CASE/pipewire.log" 2>&1 & sleep 1.5
	wireplumber > "$CASE/wireplumber.log" 2>&1 & pipewire-pulse > "$CASE/pipewire-pulse.log" 2>&1 & sleep 1.5
	pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=rig-null media.class=Audio/Sink object.linger=true audio.position=[FL FR] }' > "$CASE/pw-node.txt" 2>&1
	wpctl status > "$CASE/wpctl.txt" 2>&1
fi
if [ "${WIDGETS:-0}" = 1 ]; then
	for b in /usr/bin/ksystemstats /usr/lib/x86_64-linux-gnu/libexec/ksystemstats /usr/libexec/ksystemstats; do
		if [ -x "$b" ]; then "$b" > "$CASE/ksystemstats.log" 2>&1 & break; fi
	done
fi
python3 /webcad/drive.py "$STEPS" > "$CASE/drive.log" 2>&1
st=$?
grep -E 'kde_stereo|set_content|stereo_depth|depth_limits' "$CASE/browser.out" > "$CASE/browser-stereo-wire.txt" 2>/dev/null
grep -E 'WebGLStereo|Stereo camera|stereo' "$CASE/browser.out" | grep -v -E 'kde_stereo|wl_' > "$CASE/browser-webglstereo.txt" 2>/dev/null
xz -T1 -f "$CASE/browser.out" 2>/dev/null
exit 0
