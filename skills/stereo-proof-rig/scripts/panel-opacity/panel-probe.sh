#!/bin/bash
# SPDX-License-Identifier: MIT
# DESKTOP_PROBE of queue row 685 for login-splash/login.sh: inside the person's session, once the desktop is up,
# Plasma's own state of every panel (state-start.json), the panel over a black and a white wallpaper with no window
# (free-*.png), then the same with a plain opaque window maximized (max-*.png), then the pictures named in PICS over
# Stereo Image with the window still maximized (pic-NAME.png). KWin's frames go beside each step (win-*.json).
# Env: CASE, DOCKS (panels expected, default 1), PICS ("NAME=PATH ..."), MAXONLY (skip the no-window captures).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
P="python3 $HERE/probe685.py"
log() { echo "$(date -u +%H:%M:%S.%N) $*" >> "$CASE/probe.log"; }
fail() { log "FAIL $*"; echo "FAIL $*" >> "$CASE/probe-fail.txt"; }
mkdir -p "$CASE/walls"
python3 -c "
from PIL import Image
for n, c in (('black', 0), ('white', 255)):
    Image.new('RGB', (1920, 1080), (c, c, c)).save('$CASE/walls/' + n + '.png')"
$P waitdocks start "${DOCKS:-1}" > "$CASE/win-start.json" 2>>"$CASE/probe.log" || fail "no panel"
$P state state-start > /dev/null 2>>"$CASE/probe.log" || fail "state"
cp "$HOME/.config/plasmashellrc" "$CASE/plasmashellrc-start" 2>/dev/null
if [ -z "${MAXONLY:-}" ]; then
	for n in black white; do
		$P wall "$CASE/walls/$n.png" 2>>"$CASE/probe.log" || fail "wall $n"
		sleep 1.5
		$P stable "free-$n" 2>>"$CASE/probe.log" || fail "shot free-$n"
		log "shot free-$n"
	done
fi
QT_QPA_PLATFORM=wayland WAYLAND_DISPLAY=wayland-0 python3 "$HERE/maxwin.py" > "$CASE/maxwin.log" 2>&1 & wp=$!
for i in $(seq 40); do grep -q shown "$CASE/maxwin.log" 2>/dev/null && break; sleep 0.25; done
sleep 1
$P maximize probe-max 2>>"$CASE/probe.log" || fail "maximize"
$P waitmax max probe-max > "$CASE/win-max.json" 2>>"$CASE/probe.log" || fail "window not maximized"
for n in black white; do
	$P wall "$CASE/walls/$n.png" 2>>"$CASE/probe.log" || fail "wall $n"
	sleep 1.5
	$P stable "max-$n" 2>>"$CASE/probe.log" || fail "shot max-$n"
	log "shot max-$n"
done
for nw in ${PICS:-}; do
	n=${nw%%=*}; w=${nw#*=}
	$P wall "$w" org.sparky.stereoimage 2>>"$CASE/probe.log" || { fail "picture $n"; continue; }
	sleep 3
	$P stable "pic-$n" 2>>"$CASE/probe.log" || fail "shot pic-$n"
	log "shot pic-$n"
done
$P waitdocks end "${DOCKS:-1}" > "$CASE/win-end.json" 2>>"$CASE/probe.log" || fail "panels at the end"
$P state state-end > /dev/null 2>>"$CASE/probe.log" || fail "state at the end"
kill "$wp" 2>/dev/null; wait "$wp" 2>/dev/null
log "probe done"
exit 0
