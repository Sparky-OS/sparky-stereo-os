#!/bin/bash
# SPDX-License-Identifier: MIT
# PROBE_MORE of the rows: open the desktop widget's settings with its own Set location button, capture the
# Weather Station page and read its texts; with CHOOSE=1 also choose a place by hand on that page as a person does
# (type in the search field, take the first result, press OK), then read the saved configuration.
set -u
P=$CASE/probe; mkdir -p "$P"
export WAYLAND_DISPLAY=wayland-0
qdbus=/usr/lib/qt6/bin/qdbus
script() { "$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }
fi=/rig-tools/fi/fakeinput
# Plasma's scripting call showConfigurationInterface() does nothing in 6.7 (shell/scripting/widget.cpp): open the
# settings as a person does, from the widget's context menu, with one fake input client kept connected
mkfifo "$P/fi-cmd" "$P/fi-ack"
exec 7<>"$P/fi-cmd" 8<>"$P/fi-ack"
"$fi" --serve "$P/fi-cmd" "$P/fi-ack" > "$P/fakeinput.log" 2>&1 &
fipid=$!
send() { printf '%s\n' "$*" >&7; read -t 10 -r r <&8; echo "$* -> $r" >> "$P/fi-steps.txt"; }
# the widget's own "Set location…" button, shown with every location message (OPEN_LABEL in another language)
python3 /rig-scripts/system-monitor/atspi_dump.py plasmashell "$P/open-atspi.json" > /dev/null 2>&1
item=$(python3 /rig/atspi-texts.py "$P/open-atspi.json" --center "${OPEN_LABEL:-Set location…}" "button" 2>> "$P/fi-steps.txt")
echo "Set location at $item" >> "$P/fi-steps.txt"
if [ -n "$item" ]; then send "m:$item" s:200 b:272; fi
sleep 5
python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/settings.png" > /dev/null 2>> "$P/shot-errors.txt"
python3 /rig-scripts/system-monitor/atspi_dump.py plasmashell "$P/settings-atspi.json" > /dev/null 2>&1
python3 /rig/atspi-texts.py "$P/settings-atspi.json" > "$P/settings-texts.txt" 2>&1
if [ "${CHOOSE:-0}" = 1 ]; then
	# the search field has the focus when the page opens: L o n d o n
	send k:38 s:60 k:24 s:60 k:49 s:60 k:32 s:60 k:24 s:60 k:49
	sleep 4
	# CHOOSE_DOWN: that many steps down the result list (the search field passes Down to the list)
	for i in $(seq "${CHOOSE_DOWN:-0}"); do send k:108 s:150; done
	sleep 1
	python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/settings-chosen.png" > /dev/null 2>> "$P/shot-errors.txt"
	python3 /rig-scripts/system-monitor/atspi_dump.py plasmashell "$P/settings-chosen-atspi.json" > /dev/null 2>&1
	python3 /rig/atspi-texts.py "$P/settings-chosen-atspi.json" > "$P/settings-chosen-texts.txt" 2>&1
	# AT-SPI gives a window's boxes relative to its surface on Wayland: add the dialog's client origin from KWin
	python3 /rig-scripts/kwin_windows.py "$CASE/session.log" > "$P/windows.json" 2>> "$P/fi-steps.txt"
	ok=$(python3 /rig/atspi-texts.py "$P/settings-chosen-atspi.json" --center "${OK_LABEL:-OK}" --window "$P/windows.json" 2>> "$P/fi-steps.txt")
	echo "OK at $ok" >> "$P/fi-steps.txt"
	if [ -n "$ok" ]; then send "m:$ok" s:150 b:272; fi
	sleep 3
	cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$P/appletsrc-after-choice.txt" 2>/dev/null
	python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/after-choice.png" > /dev/null 2>> "$P/shot-errors.txt"
fi
kill "$fipid" 2>/dev/null
exit 0
