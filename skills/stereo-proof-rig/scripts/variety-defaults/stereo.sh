# stereo.sh (SCENARIO): the stereo-wallpapers.patch behaviour, before and after. The desktop's wallpaper type is set to
# the edition's Stereo Image (org.sparky.stereoimage), Stereo Variety runs (by itself, or started as from the menu), and
# is given in turn, by `variety --set` as a person's own choice: a JPS pair (right eye first), a PNS pair marked left eye
# first (sTER mode 1) and a flat JPEG (the 2D control). After each, Stereo KWin's capture of the screen (ScreenShot2:
# both eyes side by side when the screen shows stereo content) and where each eye's bar is (stereo-eyes.py).
plasma_js "for (let d of desktops()) { d.wallpaperPlugin = 'org.sparky.stereoimage'; }" > "$CASE/set-stereoimage.txt"
python3 /lane/make-pairs.py "$HOME/pairs" "$W" "$H" > "$CASE/pairs.txt" 2>&1
if ! wait_for '[ -n "$(variety_pid)" ]' 75; then mark "started by hand"; session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 & wait_for '[ -n "$(variety_pid)" ]' 20; fi
mark "variety running"
sleep 15
for f in pair.jps pair.pns flat.jpg; do
	before=$(wallpapers)
	session_run /usr/bin/variety --set "$HOME/pairs/$f" > "$CASE/set-$f.log" 2>&1
	wait_for '[ "$(wallpapers)" != "$before" ]' 40 || mark "$f: wallpaper not changed"
	sleep 6
	wallpapers > "$CASE/wallpapers-$f.txt"
	python3 /lane/capture.py "$CASE/capture-$f.png" > "$CASE/capture-$f.json" 2>&1
	mark "$f: $(python3 /lane/stereo-eyes.py "$CASE/capture-$f.png" "$W" 2>&1 | tail -1)"
done
