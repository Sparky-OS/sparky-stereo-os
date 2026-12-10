# metered.sh (SCENARIO): Stereo Variety running PHASE_A seconds with the connection as METERED_AT_START, then the other
# state for PHASE_B seconds; the counting proxy's lines and the notifications are marked at each step.
if ! wait_for '[ -n "$(variety_pid)" ]' 75; then mark "started by hand"; session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 & wait_for '[ -n "$(variety_pid)" ]' 20; fi
mark "variety running"
sleep "${PHASE_A:-90}"
mark "phase A ($(cat "$XDG_RUNTIME_DIR/metered")): proxy lines $(wc -l < "$CASE/proxy.log"), notifies $(notifies)"
cp "$CASE/proxy.log" "$CASE/proxy-phaseA.log"; wallpapers > "$CASE/wallpapers-A.txt"
if [ "$(cat "$XDG_RUNTIME_DIR/metered")" = metered ]; then echo unmetered; else echo metered; fi > "$XDG_RUNTIME_DIR/metered.new"
mv "$XDG_RUNTIME_DIR/metered.new" "$XDG_RUNTIME_DIR/metered"
sleep "${PHASE_B:-90}"
mark "phase B ($(cat "$XDG_RUNTIME_DIR/metered")): proxy lines $(wc -l < "$CASE/proxy.log"), notifies $(notifies)"
wallpapers > "$CASE/wallpapers-B.txt"
ls "$HOME/.config/variety/Downloaded" > "$CASE/downloaded.txt" 2>&1
