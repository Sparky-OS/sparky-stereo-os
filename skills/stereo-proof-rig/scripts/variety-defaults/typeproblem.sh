# typeproblem.sh (SCENARIO): continuation 4, step 1: the wallpaper type the global theme names is not installed (the
# row's image has the plugin's package removed). At the login: every desktop's type, the shell's log line, and what the
# problems engine keeps for the person (sparky-stereo-problems list, in the session's language) and the notifier's
# notification. Then, with NEW_OUTPUT=1, a second output enabled as later.sh does, and the same again. Made to finish
# inside the row's 60 s.
desks() { plasma_js "for (let d of desktops()) print('id=' + d.id + ' screen=' + d.screen + ' type=' + d.wallpaperPlugin + ';');"; }
sleep 8
desks > "$CASE/desktops-at-login.txt"
grep -a 'named for a new desktop is not installed\|Could not tell the person\|Could not clear' "$CASE/session.log" > "$CASE/shell-log.txt" 2>/dev/null
session_run sparky-stereo-problems list > "$CASE/problems-list.txt" 2>&1
mark "desktops $(tr -d '\n' < "$CASE/desktops-at-login.txt" | head -c 300); problems listed $(grep -c . "$CASE/problems-list.txt")"
if [ "${NEW_OUTPUT:-0}" = 1 ]; then
	session_run kscreen-doctor -j > "$CASE/outputs-at-login.json" 2> /dev/null
	second=$(python3 -I -c 'import json, sys
o = sorted(json.load(open(sys.argv[1]))["outputs"], key=lambda o: o["id"]); print(" ".join(x["name"] for x in o if not x["enabled"]))' "$CASE/outputs-at-login.json")
	if [ -n "$second" ]; then
		session_run kscreen-doctor "output.$second.enable" "output.$second.position.$W,0" "output.$second.priority.2" > "$CASE/enable.log" 2>&1
		sleep 6
		desks > "$CASE/desktops-after-output.txt"
		session_run sparky-stereo-problems list > "$CASE/problems-list-after.txt" 2>&1
		mark "after the second output: $(tr -d '\n' < "$CASE/desktops-after-output.txt" | head -c 300)"
	fi
fi
grep -a -A12 'member=Notify' "$CASE/notifications.txt" | grep -a 'string "' | grep -a -v '"sparky\|":1\.\|image-path\|desktop-entry\|urgency\|x-kde\|sender-pid' > "$CASE/notify-strings.txt" 2>/dev/null
mark "scenario steps done"
