#!/bin/bash
# SPDX-License-Identifier: MIT
# USER_SETUP for login-splash/login.sh (row 635, the first video wallpapers): the person's account before its first login.
# Env: LOCKCLIP (a file URL: the lock screen's wallpaper is the video wallpaper with that clip; unset = the
# lock screen's own default). The show of screensavers is off so a manual lock shows the lock screen at once.
# PW=1: a PipeWire and a WirePlumber of the container's own start before KWin, for KWin's screencast (an image that
# has them installed).
set -eu
if [ "${PW:-0}" = 1 ]; then
	setsid pipewire > "$CASE/pipewire.log" 2>&1 < /dev/null &
	for i in $(seq 100); do [ -S "$XDG_RUNTIME_DIR/pipewire-0" ] && break; sleep 0.05; done
	setsid wireplumber > "$CASE/wireplumber.log" 2>&1 < /dev/null &
	sleep 1
fi
kwriteconfig6 --file stereoshowrc --group General --key Enabled false
kwriteconfig6 --file kscreenlockerrc --group Daemon --key Timeout 0
kwriteconfig6 --file kscreenlockerrc --group Daemon --key LockOnResume false
if [ -n "${LOCKCLIP:-}" ]; then
	kwriteconfig6 --file kscreenlockerrc --group Greeter --key WallpaperPlugin org.kde.video
	kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.video --group General --key Video "$LOCKCLIP"
	kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.video --group General --key Muted true
fi
