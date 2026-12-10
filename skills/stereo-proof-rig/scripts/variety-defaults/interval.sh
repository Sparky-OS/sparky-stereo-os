# interval.sh (SCENARIO): a new account's first login kept for 230 s after Stereo Variety started: the desktop's wallpaper
# and the tray icon every 5 s (timeline.txt, seconds since Variety started), each change marked; afterwards every picture
# Variety set (its own log, variety.log) with its size. START_BY_HAND=1 as in firstlogin.sh.
if wait_for '[ -n "$(variety_pid)" ]' "${WAIT:-75}"; then mark "variety running by itself"; else mark "variety NOT running by itself"; fi
if [ -z "$(variety_pid)" ] && [ "${START_BY_HAND:-0}" = 1 ]; then
	mark "started by hand"; session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 &
	wait_for '[ -n "$(variety_pid)" ]' 20
fi
t0=$(date +%s); last=""
while [ $(( $(date +%s) - t0 )) -lt "${KEEP:-230}" ]; do
	now=$(wallpapers | tr '\n' ' ')
	icon=$(python3 -I /lane/sni.py list 2> /dev/null | python3 -I -c 'import json, sys; print(next((i.get("IconName") for i in json.load(sys.stdin) if i.get("Id") == "variety"), ""))' 2> /dev/null)
	echo "$(( $(date +%s) - t0 )) $now icon=$icon" >> "$CASE/timeline.txt"
	[ "$now" != "$last" ] && mark "wallpaper at $(( $(date +%s) - t0 )) s: $now"
	last=$now
	sleep 5
done
grep -a "Calling set_wallpaper with" "$HOME/.config/variety/variety.log" > "$CASE/set-wallpaper.txt" 2> /dev/null
python3 -I -c 'import re, sys
from PIL import Image
for line in open(sys.argv[1]):
    p = re.search(r"Calling set_wallpaper with (.*)'"'"'$", line.rstrip("\n")).group(1)
    print(line[6:29], Image.open(p).size, p)' "$CASE/set-wallpaper.txt" > "$CASE/set-wallpaper-sizes.txt" 2>&1
grep -E '^(change_interval|change_on_start|icon|min_size|min_size_enabled) ' "$HOME/.config/variety/variety.conf" > "$CASE/interval-settings.txt" 2>&1
