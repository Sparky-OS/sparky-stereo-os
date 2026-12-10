# types.sh (SCENARIO): continuation 1, step 1. The new account's wallpaper type, read from Plasma (desktops()) and from
# its saved settings; then, on WALLTYPE (empty: the account's own type), what the screen shows when Stereo Variety sets
# each file of FILES (paths in the container, separated by spaces) by `variety --set`, as a person's own choice: the
# wallpaper Plasma holds, Stereo KWin's capture of the screen and eye-compare.py against the file. The Commons pairs are
# saved first by the source's own code (commons-save.py). Made to finish inside the row's 60 s bound.
plasma_js "print(desktops().map(d => d.wallpaperPlugin).join(' '))" > "$CASE/type-at-login.txt"
wallpapers > "$CASE/wallpaper-at-login.txt"
cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$CASE/appletsrc-at-login.txt" 2> /dev/null
if [ -n "${WALLTYPE:-}" ]; then
	plasma_js "for (let d of desktops()) { d.wallpaperPlugin = '$WALLTYPE'; }" > "$CASE/set-type.txt"
fi
python3 /lane/make-pairs.py "$HOME/pairs" "$W" "$H" > "$CASE/pairs.txt" 2>&1
python3 /lane/commons-save.py "$HOME/pairs" "$HOME/.config/variety/Downloaded/wikimedia_commons_stereo" > "$CASE/commons-save.txt" 2>&1
echo "commons-save exit $?" >> "$CASE/commons-save.txt"
plasma_js "print(desktops().map(d => d.wallpaperPlugin).join(' '))" > "$CASE/type-used.txt"
session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 &
wait_for '[ -n "$(owner com.peterlevi.Variety)" ]' 20 && mark "variety on the bus" || mark "variety NOT on the bus"
n=0
for f in ${FILES:-}; do
	n=$((n + 1)); before=$(wallpapers)
	session_run /usr/bin/variety --set "$f" > "$CASE/set-$n.log" 2>&1
	wait_for '[ "$(wallpapers)" != "$before" ]' 10 || mark "$n: wallpaper not changed"
	sleep 3
	wallpapers > "$CASE/wallpapers-$n.txt"
	python3 /lane/capture.py "$CASE/capture-$n.png" > "$CASE/capture-$n.json" 2>&1
	mark "$n $f: $(python3 /lane/eye-compare.py "$CASE/capture-$n.png" "$W" "$f" 2>&1 | tail -1)"
	case $f in */pairs/*|*/Rig_*) mark "$n bars: $(python3 /lane/stereo-eyes.py "$CASE/capture-$n.png" "$W" 2>&1 | tail -1)" ;; esac
done
