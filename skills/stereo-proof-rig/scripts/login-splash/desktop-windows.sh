#!/bin/bash
# A DESKTOP_PROBE for login.sh (row 642 continuation 10): KWin's own list of windows once the desktop is up, CASE/windows.json.
python3 /rig-scripts/kwin_windows.py "$CASE/session.log" > "$CASE/windows.json" 2> "$CASE/windows.err"
exit 0
