# settingspage.sh (SCENARIO): continuation 5, the stereo layer's options in Stereo Image's settings page. A new account
# picks the flat 3440x1440 picture (PIC, from /pics) in Stereo Image; then the wallpaper's settings open as a person opens
# them outside the desktop (kcmshell6 kcm_wallpaper, the page System Settings shows); the page's tree is read through
# AT-SPI (the layer's "Enable 3D" check box and the "3D Input Format" button). STEP=enable3d: "Enable 3D" unticked and
# Apply pressed, as a person does; STEP=notmono: the "3D Input Format" menu opened and "Not 3D" chosen, then Apply;
# STEP=menu (menu-off: "Enable 3D" unticked first): the menu opened and its "Swap left and right eyes" item read.
# STEP=tick: the check box's state read (checked or not), "Enable 3D" pressed and Apply (on a moved account: SEED_HOME
# and SKIP_PICK=1, the desktop as the move left it). THEN_PAIR=FILE (from /pics): after the step, Variety sets that pair.
# The desktop's settings, the per-file store and a capture of the output after each. Made to finish inside the row's 60 s.
mkdir -p "$HOME/Pictures"
pic=$HOME/Pictures/$(basename "$PIC")
cp /pics/"$(basename "$PIC")" "$pic"
# Variety sets FILE; wait until the desktop's Image names it, and send it once more if a starting Variety dropped it
variety_sets() { local file=$1 n
	for n in 1 2; do
		/usr/bin/variety --set "$file" >> "$CASE/variety-set.log" 2>&1
		if wait_for 'plasma_js "for (let d of desktops()) { d.currentConfigGroup = [\"Wallpaper\", d.wallpaperPlugin, \"General\"]; print(d.readConfig(\"Image\")); }" | grep -qF "$(basename "$file")"' 12; then
			mark "Variety set $file (try $n)"; sleep 4; return 0
		fi
	done
	mark "Variety did not set $file"; return 1
}
settings() { plasma_js "for (let d of desktops()) { d.currentConfigGroup = ['Wallpaper', d.wallpaperPlugin, 'General']; print(d.wallpaperPlugin + ' ' + d.configKeys.map(k => k + '=' + d.readConfig(k)).join(';')); }"; }
[ "${SKIP_PICK:-0}" = 1 ] || plasma_js "for (let d of desktops()) { d.wallpaperPlugin = 'org.sparky.stereoimage'; d.currentConfigGroup = ['Wallpaper', 'org.sparky.stereoimage', 'General']; d.writeConfig('Image', 'file://$pic'); }" > "$CASE/set.txt"
settings > "$CASE/settings-before.txt"
sleep 4
python3 /lane/capture.py "$CASE/capture-before.png" > "$CASE/capture-before.json" 2>&1
session_run setsid kcmshell6 kcm_wallpaper > "$CASE/kcm.log" 2>&1 &
if python3 /lane/atspi.py wait kcmshell6 "check box" "~3D" 20; then mark "page shows the check box"; else mark "no check box"; fi
sleep 2
python3 /lane/atspi.py tree kcmshell6 > "$CASE/page-tree.txt" 2>&1
python3 /lane/capture.py "$CASE/capture-page.png" > "$CASE/capture-page.json" 2>&1
case ${STEP:-none} in
tick)
	python3 /lane/atspi.py extents kcmshell6 "check box" "Enable 3D" > "$CASE/box-before.txt" 2>&1
	mark "box before: $(head -1 "$CASE/box-before.txt" | grep -o 'checked [A-Za-z]*')"
	python3 /lane/atspi.py press kcmshell6 "check box" "Enable 3D" > "$CASE/press-enable3d.txt" 2>&1; mark "pressed Enable 3D: $?"
	sleep 1
	python3 /lane/atspi.py extents kcmshell6 "check box" "Enable 3D" > "$CASE/box-after.txt" 2>&1
	mark "box after: $(head -1 "$CASE/box-after.txt" | grep -o 'checked [A-Za-z]*')"
	python3 /lane/atspi.py press kcmshell6 button "~Apply" > "$CASE/press-apply.txt" 2>&1
	mark "pressed Apply: $?" ;;
enable3d)
	python3 /lane/atspi.py press kcmshell6 "check box" "~3D" > "$CASE/press-enable3d.txt" 2>&1; mark "pressed Enable 3D: $?"
	sleep 1
	python3 /lane/atspi.py press kcmshell6 button "~Apply" > "$CASE/press-apply.txt" 2>&1
	mark "pressed Apply: $?" ;;
notmono)
	python3 /lane/atspi.py press kcmshell6 button "~3D" > "$CASE/press-menu.txt" 2>&1
	mark "opened the menu: $?"
	sleep 1
	python3 /lane/atspi.py tree kcmshell6 > "$CASE/menu-tree.txt" 2>&1
	for role in "radio menu item" "check menu item" "menu item"; do
		python3 /lane/atspi.py press kcmshell6 "$role" "~Not 3D" >> "$CASE/press-not3d.txt" 2>&1 && { mark "chose Not 3D as $role"; break; }
	done
	sleep 1
	python3 /lane/atspi.py press kcmshell6 button "~Apply" > "$CASE/press-apply.txt" 2>&1
	mark "pressed Apply: $?" ;;
menu|menu-off)
	# the "3D Input Format" menu opened (with "Enable 3D" unticked first for menu-off, not applied): is
	# "Swap left and right eyes" offered? The layer offers it for a picture its program shows as a pair (shownAsPair).
	if [ "$STEP" = menu-off ]; then
		python3 /lane/atspi.py press kcmshell6 "check box" "~3D" > "$CASE/press-enable3d.txt" 2>&1; mark "unticked Enable 3D: $?"
		sleep 1
	fi
	python3 /lane/atspi.py press kcmshell6 button "~3D" > "$CASE/press-menu.txt" 2>&1; mark "opened the menu: $?"
	sleep 1
	python3 /lane/atspi.py extents kcmshell6 "menu item" "Swap left and right eyes" > "$CASE/swap-item.txt" 2>&1
	mark "swap item: $(head -1 "$CASE/swap-item.txt" | grep -o 'enabled [A-Za-z]*')"
	python3 /lane/atspi.py tree kcmshell6 > "$CASE/menu-tree.txt" 2>&1
	python3 /lane/capture.py "$CASE/capture-menu.png" > "$CASE/capture-menu.json" 2>&1 ;;
esac
sleep 4
if [ -n "${THEN_PAIR:-}" ]; then
	# the person closes the settings window, as before the slideshow changes the picture (an open page writes its own
	# picture back: seen in a row of continuation 6)
	kill $(pgrep -u "$(id -u)" -x kcmshell6) 2> /dev/null
	wait_for '[ -z "$(pgrep -u "$(id -u)" -x kcmshell6)" ]' 10 && mark "settings window closed" || mark "settings window still open"
	pair=$HOME/Pictures/$(basename "$THEN_PAIR")
	cp /pics/"$(basename "$THEN_PAIR")" "$pair"
	wait_for '[ -n "$(variety_pid)" ]' 10 || { session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 & wait_for '[ -n "$(variety_pid)" ]' 15; }
	variety_sets "$pair"
fi
settings > "$CASE/settings.txt"
cat "${XDG_STATE_HOME:-$HOME/.local/state}/stereo-policy/files" > "$CASE/file-choices.txt" 2>&1
python3 /lane/capture.py "$CASE/capture.png" > "$CASE/capture.json" 2>&1
mark "settings $(tr -d '\n' < "$CASE/settings.txt" | head -c 300)"
