# later.sh (SCENARIO): continuation 3, step 1: desktops Plasma creates after the first login. Run with OUTPUTS=2 (the
# second output saved disabled before the login, outputs-setup.sh). At the login: every desktop Plasma has (activity,
# screen, type, the type's settings, Folder View's arrangement). Then the second output is enabled while the session
# runs (kscreen-doctor, as Display Settings does), which plasmashell takes as a screen connected (ShellCorona::addOutput):
# the desktops again and a ScreenShot2 capture of each output. The added output gets priority 2, so the screen in use
# stays the primary one, as when a monitor is plugged in beside it (KWin would otherwise make the enabled output primary
# and Plasma would move the first desktop and its panel there: Plasma's screen 0 is the primary). Plasma's screen number
# is the output's priority less one; outputs-*.json keep the priorities for that mapping. With NEW_ACTIVITY=1, then an
# activity made the way System Settings' Activities page makes one (kactivitymanagerd's AddActivity) and switched to
# (SetCurrentActivity, as the activity switcher does): the desktops again and a capture of each output. Made to finish
# inside the row's 60 s.
desks() {
	plasma_js "for (let a of activities()) for (let d of desktopsForActivity(a)) { d.currentConfigGroup = ['Wallpaper', d.wallpaperPlugin, 'General']; const kv = d.configKeys.map(k => k + '=' + d.readConfig(k)).join(';'); d.currentConfigGroup = ['General']; print((a === currentActivity() ? '*' : ' ') + a + ' id=' + d.id + ' screen=' + d.screen + ' type=' + d.wallpaperPlugin + ' arrangement=' + d.readConfig('arrangement') + ' wallpaper[' + kv + ']'); }"
}
count_desks() { plasma_js "print(desktopsForActivity(currentActivity()).length)" | tr -dc 0-9; }
# evaluateScript's reply is the printed text inside a GVariant tuple, ('TEXT',)
js_text() { plasma_js "$1" | sed -n "s/^('\(.*\)',)$/\1/p" | tr -d '[:space:]'; }
kd() { session_run kscreen-doctor "$@"; }
cap() { python3 -I -c 'import sys; sys.path.insert(0, "/lane"); import capture, json
from PIL import Image
info, px = capture.capture("CaptureScreen", (sys.argv[1],)); Image.fromarray(px, "RGB").save(sys.argv[2])
print(json.dumps({k: (v if isinstance(v, (int, float, str, bool)) else str(v)) for k, v in info.items()}))' "$1" "$CASE/$2.png" > "$CASE/$2.json" 2>&1; }
desks > "$CASE/desktops-at-login.txt"
mark "desktops at login $(count_desks)"
kd -j > "$CASE/outputs-at-login.json" 2> /dev/null
second=$(python3 -I -c 'import json, sys
o = sorted(json.load(open(sys.argv[1]))["outputs"], key=lambda o: o["id"]); print(" ".join(x["name"] for x in o if not x["enabled"]))' "$CASE/outputs-at-login.json")
first=$(python3 -I -c 'import json, sys
o = sorted(json.load(open(sys.argv[1]))["outputs"], key=lambda o: o["id"]); print(" ".join(x["name"] for x in o if x["enabled"]))' "$CASE/outputs-at-login.json")
mark "outputs $first ${second:-none}; enabled at login: $(python3 -I -c 'import json, sys
print(" ".join(o["name"] for o in json.load(open(sys.argv[1]))["outputs"] if o["enabled"]))' "$CASE/outputs-at-login.json")"
if [ -n "$second" ]; then
	kd "output.$second.enable" "output.$second.position.$W,0" "output.$second.priority.2" > "$CASE/enable.log" 2>&1
	mark "enable exit $?"
	wait_for '[ "$(count_desks)" -ge 2 ]' 15 && mark "second desktop there" || mark "second desktop NOT there"
	sleep 4
	kd -j > "$CASE/outputs-after-enable.json" 2> /dev/null
	desks > "$CASE/desktops-after-output.txt"
	for o in $first $second; do cap "$o" "capture-output-$o"; done
	mark "captured $first $second"
fi
if [ "${NEW_ACTIVITY:-0}" = 1 ]; then
	act=$(gdbus call --session --dest org.kde.ActivityManager --object-path /ActivityManager/Activities --method org.kde.ActivityManager.Activities.AddActivity "Later" 2>&1 | sed -n "s/^('\(.*\)',)$/\1/p")
	mark "activity added: ${act:-none}"
	gdbus call --session --dest org.kde.ActivityManager --object-path /ActivityManager/Activities --method org.kde.ActivityManager.Activities.SetCurrentActivity "$act" > "$CASE/set-activity.log" 2>&1
	wait_for '[ "$(js_text "print(currentActivity())")" = "$act" ]' 15 && mark "switched to $act" || mark "NOT switched"
	sleep 4
	desks > "$CASE/desktops-after-activity.txt"
	for o in $first $second; do cap "$o" "capture-activity-$o"; done
	mark "captured the activity's screens"
fi
qdbus6 org.kde.plasmashell /MainApplication quit > /dev/null 2>&1
wait_for '[ -z "$(owner org.kde.plasmashell)" ]' 10 && mark "plasmashell quit" || mark "plasmashell still running"
cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$CASE/appletsrc-at-end.txt" 2> /dev/null
