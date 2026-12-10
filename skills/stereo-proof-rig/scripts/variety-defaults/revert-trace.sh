# revert-trace.sh (SCENARIO): continuation 7, the picture that goes back after the wallpaper's settings window.
# A new account's desktop is set to TYPE (org.sparky.stereoimage or org.kde.image) with the flat 3440x1440 picture; the
# traces start: dbus-monitor (every call to plasmashell and its signals), watch-config.py (every write of the desktop
# file with its wallpaper keys), plasmashell's own setWallpaper lines (QT_LOGGING_RULES from the row). Then the
# wallpaper's settings window (kcmshell6 kcm_wallpaper) opens, CHANGE is made (untick: "Enable 3D" unticked; fillmode:
# the positioning box one step down by the keyboard, through FAKEINPUT), Apply is pressed, and the window is closed by
# CLOSE (ok: its own OK button, as a person does; signal: ended by a signal, as continuation 6's rows did; none: left
# open), then WAIT seconds; then Variety sets the marked pair and the desktop's picture is read every second (WATCH, 16).
# CAPTURES=1: two screen captures (ScreenShot2) before Variety's change, as continuation 6's rows took. CHANGE=none:
# no settings window. SYNC=1: the pair is sent the moment Variety's service answers after its start, then DELAY s;
# SYNC=process: DELAY s after Variety's process appears, while it starts. START=hand: Variety started by the row.
# NEXT=1: after the watch, Variety sets another picture (the unmarked pair) and the row watches 8 s more.
mkdir -p "$HOME/Pictures"
pic=$HOME/Pictures/$(basename "$PIC"); cp /pics/"$(basename "$PIC")" "$pic"
pair=$HOME/Pictures/stereo-pair-3840x1080.pns; cp /pics/stereo-pair-3840x1080.pns "$pair"
TYPE=${TYPE:-org.sparky.stereoimage}
image_now() { plasma_js "for (let d of desktops()) { d.currentConfigGroup = ['Wallpaper', d.wallpaperPlugin, 'General']; print(d.id + ':' + d.wallpaperPlugin + ':' + d.readConfig('Image') + ' '); }" | tr -d "\n()',"; }
plasma_js "for (let d of desktops()) { d.wallpaperPlugin = '$TYPE'; d.currentConfigGroup = ['Wallpaper', '$TYPE', 'General']; d.writeConfig('Image', 'file://$pic'); }" > "$CASE/set.txt"
sleep 4
dbus-monitor --session "type='method_call',destination='org.kde.plasmashell'" "type='signal',sender='org.kde.plasmashell'" > "$CASE/dbus.txt" 2>&1 &
DM=$!
python3 /lane/watch-config.py "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$CASE/config-writes.txt" &
WC=$!
sleep 1
mark "traces on; picture $(image_now)"
# CAPTURES=1: the screen captured before the window opens and while it is open, as continuation 6's rows did
[ "${CAPTURES:-0}" = 1 ] && { python3 /lane/capture.py "$CASE/capture-before.png" > "$CASE/capture-before.json" 2>&1; mark "captured before"; }
if [ "${CHANGE:-untick}" != none ]; then
session_run setsid kcmshell6 kcm_wallpaper > "$CASE/kcm.log" 2>&1 &
python3 /lane/atspi.py wait kcmshell6 button "Apply" 20 && mark "page open" || mark "page did not open"
sleep 2
[ "${CAPTURES:-0}" = 1 ] && { python3 /lane/capture.py "$CASE/capture-page.png" > "$CASE/capture-page.json" 2>&1; mark "captured the page"; }
python3 /lane/atspi.py tree kcmshell6 > "$CASE/page-tree.txt" 2>&1
case ${CHANGE:-untick} in
untick)
	python3 /lane/atspi.py press kcmshell6 "check box" "Enable 3D" > "$CASE/press-change.txt" 2>&1; mark "unticked Enable 3D: $?" ;;
fillmode)
	python3 /lane/atspi.py focus kcmshell6 "combo box" "Scaled and cropped" > "$CASE/press-change.txt" 2>&1; mark "focused the positioning box: $?"
	sleep 1
	"${FAKEINPUT:?}" k:108 >> "$CASE/press-change.txt" 2>&1; mark "pressed Down: $?" ;;
esac
sleep 1
python3 /lane/atspi.py extents kcmshell6 button "Apply" > "$CASE/apply-before.txt" 2>&1
mark "Apply $(head -1 "$CASE/apply-before.txt" | grep -o 'enabled [A-Za-z]*')"
python3 /lane/atspi.py press kcmshell6 button "Apply" > "$CASE/press-apply.txt" 2>&1; mark "pressed Apply: $?"
sleep 2
mark "after Apply: $(image_now)"
case ${CLOSE:-ok} in
ok)
	python3 /lane/atspi.py press kcmshell6 button "OK" > "$CASE/press-ok.txt" 2>&1; mark "pressed OK: $?" ;;
signal)
	kill $(pgrep -u "$(id -u)" -x kcmshell6) 2> /dev/null; mark "window ended by a signal" ;;
none)
	mark "window left open" ;;
esac
if [ "${CLOSE:-ok}" != none ]; then
	wait_for '[ -z "$(pgrep -u "$(id -u)" -x kcmshell6)" ]' 10 && mark "settings window closed" || mark "settings window still open"
fi
fi
sleep "${WAIT:-0}"
# START=hand: Variety started here as a person starts it (an image whose new accounts have no autostart for it)
[ "${START:-}" = hand ] && { session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 & mark "Variety started by hand"; }
if [ "${SYNC:-}" = process ]; then
	# Variety's start (its autostart waits 20 s): the moment its process appears, then DELAY seconds, while it starts
	for i in $(seq 1 400); do [ -n "$(variety_pid)" ] && break; sleep 0.1; done
	[ -n "$(variety_pid)" ] && mark "Variety's process appears" || mark "no Variety process"
	sleep "${DELAY:-0}"
elif [ -n "${SYNC:-}" ]; then
	# Variety's start (its autostart waits 20 s): the moment its service answers, then DELAY seconds
	wait_for 'gdbus introspect --session --dest com.peterlevi.Variety --object-path /com/peterlevi/Variety > /dev/null 2>&1' 40 && mark "Variety's service answers" || mark "Variety's service does not answer"
	sleep "${DELAY:-0}"
else
	wait_for '[ -n "$(variety_pid)" ]' 10 || { session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 & wait_for '[ -n "$(variety_pid)" ]' 15; }
fi
/usr/bin/variety --set "$pair" > "$CASE/variety-set.log" 2>&1
mark "Variety asked to set the pair"
for t in $(seq 1 ${WATCH:-16}); do sleep 1; mark "t+${t}s $(image_now)"; done
python3 /lane/capture.py "$CASE/capture.png" > "$CASE/capture.json" 2>&1
if [ "${NEXT:-0}" = 1 ]; then
	# does it last? Variety's next change, another picture, watched for 8 s
	next=$HOME/Pictures/unmarked-pair-3840x1080.jpg; cp /pics/unmarked-pair-3840x1080.jpg "$next"
	/usr/bin/variety --set "$next" > "$CASE/variety-next.log" 2>&1
	mark "Variety asked to set the next picture"
	for t in 1 2 3 4 5 6 7 8; do sleep 1; mark "next+${t}s $(image_now)"; done
fi
kill "$DM" "$WC" 2> /dev/null
cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$CASE/appletsrc-end"
mark "trace done"
