# slideshow.sh (SCENARIO): the desktop's wallpaper type set to KDE's Slideshow, then Stereo Variety running (by itself,
# or started as from the menu) and changing the wallpaper CHANGES times. ANSWER=use|keep presses the offer's button
# through AT-SPI as a person would, as soon as it shows (it comes with the first change, at Variety's start); Plasma's
# notification buttons are "Use Image" and "Keep Slideshow", role "button" (as at-spi2-core 2.62 names it; never "push button").
# Counted per change: the published script's kdialog popups (Notify calls) and the offers.
plasma_js "for (let d of desktops()) { d.wallpaperPlugin = 'org.kde.slideshow'; }" > "$CASE/set-slideshow.txt"
wallpapers > "$CASE/wallpapers-0.txt"
if ! wait_for '[ -n "$(variety_pid)" ]' 75; then mark "started by hand"; session_run setsid /usr/bin/variety > "$CASE/variety-hand.log" 2>&1 & wait_for '[ -n "$(variety_pid)" ]' 20; fi
mark "variety running"
popups() { grep -a -c 'Unsupported plugin detected' "$CASE/notifications.txt"; }
offers() { grep -a -c 'Variety can change the wallpaper only where' "$CASE/notifications.txt"; }
if [ "${ANSWER:-none}" != none ]; then
	label=$([ "$ANSWER" = use ] && echo '~Use ' || echo '~Keep ')
	if python3 /lane/atspi.py wait plasmashell button "$label" 60; then
		python3 /lane/atspi.py press plasmashell button "$label" > "$CASE/press.txt" 2>&1; mark "pressed $label: $?"
	else
		mark "no button $label"; python3 /lane/atspi.py tree plasmashell > "$CASE/atspi-tree.txt" 2>&1
	fi
	sleep 5
else
	sleep 25
fi
mark "start: unsupported popups $(popups), kdialog windows $(grep -a -c "ADDED kdialog" "$CASE/session.log"), offers $(offers)"
wallpapers > "$CASE/wallpapers-start.txt"
for n in $(seq "${CHANGES:-3}"); do
	/usr/bin/variety --next > /dev/null 2>&1; sleep 12
	mark "change $n: unsupported popups $(popups), kdialog windows $(grep -a -c "ADDED kdialog" "$CASE/session.log"), offers $(offers)"
	wallpapers > "$CASE/wallpapers-$n.txt"
done
