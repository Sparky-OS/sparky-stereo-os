#!/bin/bash
# SPDX-License-Identifier: MIT
# DESKTOP_PROBE for login-splash/login.sh (row 635, the first video wallpapers), run inside the session after the desktop is up.
# Env: CASE, N (outputs), CLIP (a file URL: the desktop's wallpaper becomes the video wallpaper with it; unset = the
# desktop keeps its default), SHOTS_AT ("4 17": seconds after the wallpaper is set to capture the desktop),
# WINDOW=1 (a plain window in front, captured), LOCK=1 (lock, then capture the lock screen at LOCK_SHOTS seconds).
set -u
here=$(cd "$(dirname "$0")" && pwd)
# SCREENCAST=1: each capture is followed by one frame of KWin's own screencast of the output (flat-output-frame), the
# picture the output composes, kept as NAME-output.png.
shot() {
	python3 "$here/../login-splash/shot.py" Virtual-0 "$CASE/$1.png" >> "$CASE/shots.jsonl" 2>> "$CASE/shot-errors.txt"; echo "$1 $(date +%s.%N)" >> "$CASE/marks.txt"
	if [ "${SCREENCAST:-0}" = 1 ]; then
		"${FLAT_OUTPUT_FRAME:-$here/flat-output-frame}" "$CASE/$1-output.ppm" >> "$CASE/screencast.jsonl" 2>> "$CASE/screencast-errors.txt" \
			&& python3 -c "import sys; from PIL import Image; Image.open(sys.argv[1]).save(sys.argv[2])" "$CASE/$1-output.ppm" "$CASE/$1-output.png"
		echo "$1-output $(date +%s.%N)" >> "$CASE/marks.txt"
	fi
}
export WAYLAND_DISPLAY=wayland-0
{
	echo "SunkLimit=$(kreadconfig6 --file kwinrc --group StereoDepth --key SunkLimit)"
	echo "PoppedLimit=$(kreadconfig6 --file kwinrc --group StereoDepth --key PoppedLimit)"
	ls -l /usr/share/wallpapers/stereo-wallpapers 2>&1
} > "$CASE/probe-state.txt"
if [ -n "${CLIP:-}" ]; then
	dbus-send --session --print-reply --dest=org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript string:"
desktops().forEach(d => {
    d.wallpaperPlugin = 'org.kde.video';
    d.currentConfigGroup = ['Wallpaper', 'org.kde.video', 'General'];
    d.writeConfig('Video', '$CLIP');
    d.writeConfig('Muted', true);
});
print(desktops().map(d => d.wallpaperPlugin).join(','));" > "$CASE/set-wallpaper.txt" 2>&1
	echo "wallpaper-set $(date +%s.%N)" >> "$CASE/marks.txt"
fi
t0=$(date +%s.%N)
for s in ${SHOTS_AT:-4}; do
	sleep "$(python3 -c "import time;print(max(0, $t0 + $s - time.time()))")"
	shot "desktop-${s}s"
done
if [ "${WINDOW:-0}" = 1 ]; then
	QT_QPA_PLATFORM=wayland qml6 "$here/window.qml" > "$CASE/window.log" 2>&1 &
	w=$!
	sleep 4
	shot desktop-window
	kill -TERM $w 2>/dev/null; sleep 1
fi
if [ "${LOCK:-0}" = 1 ]; then
	dbus-send --session --print-reply --dest=org.freedesktop.ScreenSaver /ScreenSaver org.freedesktop.ScreenSaver.Lock > "$CASE/lock.txt" 2>&1
	l0=$(date +%s.%N)
	for s in ${LOCK_SHOTS:-6}; do
		sleep "$(python3 -c "import time;print(max(0, $l0 + $s - time.time()))")"
		shot "lock-${s}s"
	done
fi
pgrep -a kscreenlocker > "$CASE/processes.txt" 2>&1; pgrep -a plasmashell >> "$CASE/processes.txt" 2>&1
exit 0
