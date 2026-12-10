# flat.sh (SCENARIO): continuation 5, a flat picture inside the shape band (3440x1440, 2.39:1, no mark) and an unmarked
# pair (3840x1080) on the desktop. PIC names a file of /pics (copied to ~/Pictures). MODE:
#   prep-image  (on the published image) the desktop set to Plasma's Image with PIC as a person sets it (default fill),
#               then plasmashell asked to quit so it writes its file; the home kept in /case/seed for (a);
#   login       (SEED_HOME) the account of (a) logs in on the image under test: the move, then what shows;
#   pick        (b) a new account picks PIC in Stereo Image's settings, as the page writes it (plugin and Image);
#   variety     (c) PIC saved by Variety's Bing source through its own code (flat-save.py), then set by Variety;
#   enable3d    after the login of (a), what the settings page writes when the person ticks "Enable 3D" (KeepFlatPicture
#               emptied, Enable3D=true), what shows then;
#   prep-variety (on the published image) the published Variety started once (it makes its download folder), PIC saved by
#               its Bing source's own code into its Bing folder (the record in a sidecar, as that Variety leaves it),
#               Variety quit; the home kept in /case/seed;
#   earlier     (SEED_HOME from prep-variety) the account logs in on the image under test, Variety starts, its once-only
#               word for earlier downloads is waited for (30 s), then Variety sets that earlier download;
#   moved-pair  (SEED_HOME from prep-image) the moved account logs in, then Variety sets a marked pair (PAIR, from /pics).
# Each step: the desktop's type and settings, the move's state, Variety's word where it applies, a capture of the
# output. Made to finish inside the row's 60 s.
mkdir -p "$HOME/Pictures"
pic=$HOME/Pictures/$(basename "$PIC")
cp /pics/"$(basename "$PIC")" "$pic"
[ -e /pics/"$(basename "$PIC")".metadata.json ] && cp /pics/"$(basename "$PIC")".metadata.json "$pic".metadata.json  # Variety's sidecar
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
prep-variety)
	session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 &
	wait_for '[ -e "$HOME/.config/variety/Downloaded/.variety_download_folder" ]' 25 && mark "Variety made its download folder" || mark "no download folder"
	python3 /lane/flat-save.py "$pic" "$HOME/.config/variety/Downloaded/Bing" > "$CASE/flat-save.txt" 2>&1
	saved=$(grep -P "\t" "$CASE/flat-save.txt" | cut -f1 | head -1)
	mark "saved $saved"
	/usr/bin/variety --quit > "$CASE/variety-quit.log" 2>&1
	wait_for '[ -z "$(variety_pid)" ]' 15 && mark "Variety quit" || mark "Variety still running"
	ls -la "$HOME/.config/variety/Downloaded/Bing" > "$CASE/downloads.txt" 2>&1
	cat "$saved.metadata.json" > "$CASE/sidecar-prep.txt" 2>&1
	sha256sum "$saved" > "$CASE/picture-prep.sha256"
	qdbus6 org.kde.plasmashell /MainApplication quit > "$CASE/quit.txt" 2>&1
	wait_for '[ -z "$(owner org.kde.plasmashell)" ]' 15 && mark "plasmashell quit" || mark "plasmashell still running"
	sleep 1
	mkdir -p /case/seed && cp -a "$HOME"/. /case/seed/ && rm -rf /case/seed/.cache
	mark "prep done"
	return 0 2> /dev/null || exit 0 ;;
earlier)
	saved=$(ls "$HOME"/.config/variety/Downloaded/Bing/*.jpg | head -1)
	wait_for '[ -n "$(variety_pid)" ]' 15 || { session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 & wait_for '[ -n "$(variety_pid)" ]' 15; }
	if wait_for 'grep -qi "^flat_word_written *= *true" "$HOME/.config/variety/variety.conf"' 15; then mark "the flat word ran"; else mark "no flat word mark in 15 s"; fi
	cat "$saved.metadata.json" > "$CASE/sidecar-after.txt" 2>&1
	sha256sum "$saved" > "$CASE/picture-after.sha256"
	variety_sets "$saved" ;;
moved-pair)
	pair=$HOME/Pictures/$(basename "${PAIR:?}")
	cp /pics/"$(basename "$PAIR")" "$pair"
	sleep 4
	settings > "$CASE/settings-before.txt"
	python3 /lane/capture.py "$CASE/capture-before.png" > "$CASE/capture-before.json" 2>&1
	wait_for '[ -n "$(variety_pid)" ]' 15 || { session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 & wait_for '[ -n "$(variety_pid)" ]' 15; }
	variety_sets "$pair" ;;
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
	plasma_js "for (let d of desktops()) { d.currentConfigGroup = ['Wallpaper', 'org.sparky.stereoimage', 'General']; d.writeConfig('KeepFlatPicture', ''); d.writeConfig('Enable3D', true); }" > "$CASE/set-enable3d.txt"
	sleep 5
	settings > "$CASE/settings-enable3d.txt"
	python3 /lane/capture.py "$CASE/capture-enable3d.png" > "$CASE/capture-enable3d.json" 2>&1
	mark "after Enable 3D: $(tr -d '\n' < "$CASE/settings-enable3d.txt" | head -c 200)"
fi
mark "captured"
