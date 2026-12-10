# acct.sh (SCENARIO): continuation 2, step 4, the accounts. ACCT_PHASE=prep (on the published image: the account's
# desktop set as a person sets it, then plasmashell quits so it writes its file, and the home is kept in /case/seed) or
# login (on the image under test, the home given by SEED_HOME, or a new account without it: what the desktop's type and
# settings are after the login, the move's state, the problems kept, and the screen measured against the picture).
# ACCT: new | image-own | slideshow | stereo. Made to finish inside the row's 60 s bound.
own=$HOME/Pictures/own.jpg
if [ "${ACCT_PHASE:-login}" = prep ]; then
	mkdir -p "$HOME/Pictures" "$HOME/slides"
	python3 -c 'from PIL import Image, ImageDraw
im = Image.new("RGB", (1440, 1080), (40, 120, 200)); d = ImageDraw.Draw(im)
for x in range(0, 1440, 120): d.rectangle((x, 0, x + 59, 1079), fill=(230, 230, 60))
im.save("'"$own"'", quality=95)
im.resize((800, 600)).save("'"$HOME"'/slides/a.jpg")'
	case $ACCT in
	image-own) js="d.wallpaperPlugin = 'org.kde.image'; d.currentConfigGroup = ['Wallpaper', 'org.kde.image', 'General']; d.writeConfig('Image', 'file://$own'); d.writeConfig('FillMode', 1); d.writeConfig('Color', '255,0,0');" ;;
	stereo) js="d.wallpaperPlugin = 'org.sparky.stereoimage'; d.currentConfigGroup = ['Wallpaper', 'org.sparky.stereoimage', 'General']; d.writeConfig('Image', 'file://$own'); d.writeConfig('FillMode', 1); d.writeConfig('Color', '255,0,0');" ;;
	slideshow) js="d.wallpaperPlugin = 'org.kde.slideshow'; d.currentConfigGroup = ['Wallpaper', 'org.kde.slideshow', 'General']; d.writeConfig('SlidePaths', 'file://$HOME/slides/'); d.writeConfig('SlideInterval', 600);" ;;
	esac
	plasma_js "for (let d of desktops()) { $js }" > "$CASE/set.txt"
	sleep 6
	wallpapers > "$CASE/wallpapers-set.txt"
	python3 /lane/capture.py "$CASE/capture-prep.png" > "$CASE/capture-prep.json" 2>&1
	qdbus6 org.kde.plasmashell /MainApplication quit > "$CASE/quit.txt" 2>&1
	wait_for '[ -z "$(owner org.kde.plasmashell)" ]' 15 && mark "plasmashell quit" || mark "plasmashell still running"
	sleep 1
	mkdir -p /case/seed && cp -a "$HOME"/. /case/seed/ && rm -rf /case/seed/.cache
	cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$CASE/appletsrc-after-prep.txt"
	mark "prep done"
	return 0 2> /dev/null || exit 0
fi
plasma_js "print(desktops().map(d => d.wallpaperPlugin).join(' '))" > "$CASE/type-at-login.txt"
wallpapers > "$CASE/wallpaper-at-login.txt"
plasma_js "for (let d of desktops()) { d.currentConfigGroup = Array('Wallpaper', d.wallpaperPlugin, 'General'); print(d.wallpaperPlugin + ' FillMode=' + d.readConfig('FillMode') + ' Color=' + d.readConfig('Color') + ' SlidePaths=' + d.readConfig('SlidePaths') + ' SlideInterval=' + d.readConfig('SlideInterval')); }" > "$CASE/settings-at-login.txt"
cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$CASE/appletsrc-at-login.txt" 2> /dev/null
ls -la "$HOME/.local/state/sparky-stereo-look/" > "$CASE/state.txt" 2>&1
sparky-stereo-problems list > "$CASE/problems.txt" 2>&1; echo "problems list exit $?" >> "$CASE/problems.txt"
sleep 2
python3 /lane/capture.py "$CASE/capture-login.png" > "$CASE/capture-login.json" 2>&1
mark "type $(cat "$CASE/type-at-login.txt")"
if [ -n "${FILES:-}" ]; then
	session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 &
	wait_for '[ -n "$(owner com.peterlevi.Variety)" ]' 20 && mark "variety on the bus" || mark "variety NOT on the bus"
	for f in $FILES; do session_run /usr/bin/variety --set "$f" > "$CASE/set.log" 2>&1; done
	sleep 6
	mark "notifies $(notifies)"
fi
