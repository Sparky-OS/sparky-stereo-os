# flat.sh (SCENARIO): continuation 5, a flat picture inside the shape band (3440x1440, 2.39:1, no mark) and an unmarked
# pair (3840x1080) on the desktop. PIC names a file of /pics (copied to ~/Pictures). MODE:
#   prep-image  (on the published image) the desktop set to Plasma's Image with PIC as a person sets it (default fill),
#               then plasmashell asked to quit so it writes its file; the home kept in /case/seed for (a);
#   login       (SEED_HOME) the account of (a) logs in on the image under test: the move, then what shows;
#   pick        (b) a new account picks PIC in Stereo Image's settings, as the page writes it (plugin and Image);
#   variety     (c) PIC saved by Variety's Bing source through its own code (flat-save.py), then set by Variety;
#   enable3d    after the login of (a), "Enable 3D" switched on for the desktop (Enable3D=true), what shows then.
# Each step: the desktop's type and settings, the move's state, Variety's word where it applies, a capture of the
# output. Made to finish inside the row's 60 s.
mkdir -p "$HOME/Pictures"
pic=$HOME/Pictures/$(basename "$PIC")
cp /pics/"$(basename "$PIC")" "$pic"
[ -e /pics/"$(basename "$PIC")".metadata.json ] && cp /pics/"$(basename "$PIC")".metadata.json "$pic".metadata.json  # Variety's sidecar
settings() { plasma_js "for (let d of desktops()) { d.currentConfigGroup = ['Wallpaper', d.wallpaperPlugin, 'General']; print(d.wallpaperPlugin + ' ' + d.configKeys.map(k => k + '=' + d.readConfig(k)).join(';')); }"; }
case ${MODE:?} in
prep-image)
	plasma_js "for (let d of desktops()) { d.wallpaperPlugin = 'org.kde.image'; d.currentConfigGroup = ['Wallpaper', 'org.kde.image', 'General']; d.writeConfig('Image', 'file://$pic'); }" > "$CASE/set.txt"
	sleep 6
	settings > "$CASE/settings-prep.txt"
	python3 /lane/capture.py "$CASE/capture-prep.png" > "$CASE/capture-prep.json" 2>&1
	qdbus6 org.kde.plasmashell /MainApplication quit > "$CASE/quit.txt" 2>&1
	wait_for '[ -z "$(owner org.kde.plasmashell)" ]' 15 && mark "plasmashell quit" || mark "plasmashell still running"
	sleep 1
	mkdir -p /case/seed && cp -a "$HOME"/. /case/seed/ && rm -rf /case/seed/.cache
	mark "prep done"
	return 0 2> /dev/null || exit 0 ;;
login|enable3d)
	sleep 4 ;;
pick)
	plasma_js "for (let d of desktops()) { d.wallpaperPlugin = 'org.sparky.stereoimage'; d.currentConfigGroup = ['Wallpaper', 'org.sparky.stereoimage', 'General']; d.writeConfig('Image', 'file://$pic'); }" > "$CASE/set.txt"
	sleep 6 ;;
variety)
	python3 /lane/flat-save.py "$pic" "$HOME/.config/variety/Downloaded/bing" > "$CASE/flat-save.txt" 2>&1
	saved=$(grep -P "\t" "$CASE/flat-save.txt" | cut -f1 | head -1)
	wait_for '[ -n "$(variety_pid)" ]' 20 || { session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 & wait_for '[ -n "$(variety_pid)" ]' 15; }
	/usr/bin/variety --set "$saved" > "$CASE/variety-set.log" 2>&1
	sleep 10 ;;
esac
settings > "$CASE/settings.txt"
mark "settings $(tr -d '\n' < "$CASE/settings.txt" | head -c 300)"
ls -laR "$HOME/.local/state/" > "$CASE/state.txt" 2>&1
python3 /lane/capture.py "$CASE/capture.png" > "$CASE/capture.json" 2>&1
if [ "$MODE" = enable3d ]; then
	plasma_js "for (let d of desktops()) { d.currentConfigGroup = ['Wallpaper', 'org.sparky.stereoimage', 'General']; d.writeConfig('Enable3D', true); }" > "$CASE/set-enable3d.txt"
	sleep 5
	settings > "$CASE/settings-enable3d.txt"
	python3 /lane/capture.py "$CASE/capture-enable3d.png" > "$CASE/capture-enable3d.json" 2>&1
	mark "after Enable 3D: $(tr -d '\n' < "$CASE/settings-enable3d.txt" | head -c 200)"
fi
mark "captured"
