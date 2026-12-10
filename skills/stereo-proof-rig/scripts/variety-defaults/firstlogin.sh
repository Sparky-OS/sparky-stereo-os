# firstlogin.sh (SCENARIO): a new account's first login: does Stereo Variety start by itself, which windows open, what
# it set. START_BY_HAND=1: when it has not started by itself, start it as a person would, from the menu's command.
if wait_for '[ -n "$(variety_pid)" ]' "${WAIT:-75}"; then mark "variety running by itself"; else mark "variety NOT running by itself"; fi
if [ -z "$(variety_pid)" ] && [ "${START_BY_HAND:-0}" = 1 ]; then
	mark "started by hand"; session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 &
	wait_for '[ -n "$(variety_pid)" ]' 20
fi
sleep "${AFTER:-30}"
wallpapers > "$CASE/wallpapers.txt"
python3 -I /lane/sni.py list > "$CASE/tray.json" 2>&1
mark "notifies $(notifies) proxy-lines $(wc -l < "$CASE/proxy.log")"
