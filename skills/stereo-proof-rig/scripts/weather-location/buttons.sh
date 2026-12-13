#!/bin/bash
# SPDX-License-Identifier: MIT
# The DESKTOP_PROBE of the button and stall rows, inside the person's real Plasma session.
# STEP=tryagain: GeoClue is not there at first (root.sh GEO=late); a Weather Report with no place on the desktop and one
#   with a place chosen by hand on the panel; the failure said; GeoClue started; "Try Again" pressed in the widget; the
#   desktop widget finds its place and the panel widget keeps its own. NOPRESS=1: the control, nothing pressed.
# STEP=detectagain: the same, the settings opened with the widget's "Set location…", "Detect Again" pressed on the page,
#   then OK.
# STEP=stall: GeoClue stops (SIGSTOP, root.sh GEO=stall) right after it answered the new widget's CreateClient; the shell
#   is asked over D-Bus once a second during the stall and the panel's clock (seconds shown) is captured twice; the
#   failure said; after GeoClue continues, "Try Again" pressed. In another language: FAIL_TEXT (the start of the failure's
#   heading) and TRY_LABEL (the button).
set -u
P=$CASE/probe; mkdir -p "$P"
export WAYLAND_DISPLAY=wayland-0
qdbus=/usr/lib/qt6/bin/qdbus
cfg=$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc
script() { "$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }
log() { printf '%s %s\n' "$(date -u +%T.%3N)" "$*" >> "$P/steps.txt"; }
shot() { python3 /rig-scripts/login-splash/shot.py Virtual-0 "$P/$1.png" > /dev/null 2>> "$P/shot-errors.txt"; log "captured $1"; }
texts() { python3 /rig-scripts/system-monitor/atspi_dump.py plasmashell "$P/$1.json" > /dev/null 2>&1; python3 /rig/atspi-texts.py "$P/$1.json" > "$P/$1.txt" 2>&1; }
wait_text() {  # wait_text NAME TEXT SECONDS: until plasmashell shows TEXT (AT-SPI)
	local i
	for i in $(seq "$3"); do texts "$1"; grep -qF -- "$2" "$P/$1.txt" && { log "seen: $2"; return 0; }; sleep 1; done
	log "NOT seen in $3 s: $2"; return 1
}
center() { python3 /rig/atspi-texts.py "$P/$1.json" --center "$2" button 2>> "$P/steps.txt"; }
geoclue_up() { gdbus call --system --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.NameHasOwner org.freedesktop.GeoClue2 2>/dev/null | grep -q true; }
mkfifo "$P/fi-cmd" "$P/fi-ack"
exec 7<>"$P/fi-cmd" 8<>"$P/fi-ack"
/rig-tools/fi/fakeinput --serve "$P/fi-cmd" "$P/fi-ack" > "$P/fakeinput.log" 2>&1 &
fipid=$!
send() { local r; printf '%s\n' "$*" >&7; read -t 10 -r r <&8; log "input $* -> $r"; }
for i in $(seq 100); do script 'print(desktops().length)' > /dev/null 2>&1 && break; sleep 0.2; done
log "shell ready"
add_widgets() {
	script 'var d = desktops()[0]; var w = d.addWidget("org.kde.plasma.weather", 560, 120, 520, 420); print("desktop " + w.id);
var p = panels()[0]; var v = p.addWidget("org.kde.plasma.weather"); v.currentConfigGroup = ["WeatherStation"];
v.writeConfig("provider", "bbcukmet"); v.writeConfig("placeInfo", "London Biggin Hill Airport, Greater London, GB|6296597");
v.writeConfig("placeDisplayName", "London Biggin Hill Airport, Greater London, GB"); v.writeConfig("automaticLocation", false);
v.reloadConfig(); print(" panel " + v.id);' > "$P/added.txt" 2>&1
	log "added $(cat "$P/added.txt")"
}
desktop_id() { sed -n 's/^desktop \([0-9]*\).*/\1/p' "$P/added.txt"; }
wait_place() {  # wait_place SECONDS: until the desktop widget has a place
	local i id; id=$(desktop_id)
	for i in $(seq $(( $1 * 2 ))); do
		[ -n "$(python3 /rig/weathercfg.py "$cfg" "$id" placeInfo)" ] && { log "desktop widget has a place"; return 0; }
		sleep 0.5
	done
	log "desktop widget has NO place after $1 s"; return 1
}
case "${STEP:-tryagain}" in
tryagain|detectagain)
	add_widgets
	wait_text before "The location service is not available" 30
	shot before
	cp "$cfg" "$P/appletsrc-before.txt"
	if [ "$STEP" = detectagain ]; then
		xy=$(center before "Set location…"); send "m:$xy" s:200 b:272
		wait_text settings-open "Weather Report Settings" 15
	fi
	: > /run/wx769/geoclue-on
	for i in $(seq 60); do geoclue_up && break; sleep 0.5; done
	geoclue_up && log "GeoClue registered" || log "GeoClue NOT registered"
	sleep 2
	if [ "$STEP" = tryagain ] && [ -n "${NOPRESS:-}" ]; then
		# the control: GeoClue there, nothing pressed; the widget asks only when the person asks
		log "nothing pressed"
		wait_place 30
	elif [ "$STEP" = tryagain ]; then
		texts press; xy=$(center press "Try Again"); log "Try Again at $xy"; send "m:$xy" s:200 b:272
		wait_place 30
	else
		python3 /rig-scripts/kwin_windows.py "$CASE/session.log" > "$P/windows.json" 2>> "$P/steps.txt"
		texts press; xy=$(python3 /rig/atspi-texts.py "$P/press.json" --center "Detect Again" button --window "$P/windows.json" 2>> "$P/steps.txt")
		log "Detect Again at $xy"; send "m:$xy" s:200 b:272
		sleep 5
		texts settings-detected; shot settings-detected
		python3 /rig-scripts/kwin_windows.py "$CASE/session.log" > "$P/windows.json" 2>> "$P/steps.txt"
		xy=$(python3 /rig/atspi-texts.py "$P/settings-detected.json" --center OK button --window "$P/windows.json" 2>> "$P/steps.txt")
		log "OK at $xy"; send "m:$xy" s:200 b:272
		wait_place 20
	fi
	sleep "${AFTER:-5}"
	texts after; shot after
	;;
stall)
	# the tray's widget locates at the login, before the stall is armed
	for i in $(seq 60); do grep -q '^placeFromLocation=true' "$cfg" 2>/dev/null && break; sleep 0.5; done
	log "tray located: $(grep -c '^placeFromLocation=true' "$cfg" 2>/dev/null)"
	script 'var c = panels()[0].widgets("org.kde.plasma.digitalclock")[0]; c.currentConfigGroup = ["Appearance"]; c.writeConfig("showSeconds", 2); c.reloadConfig(); print(c.id);' > "$P/clock.txt" 2>&1
	sleep 2
	: > /run/wx769/arm
	log "stall armed"
	add_widgets
	for i in $(seq 40); do [ -s /run/wx769/fired ] && break; sleep 0.25; done
	log "GeoClue stopped: $(cat /run/wx769/fired 2>/dev/null)"
	# when the failure first shows in the new widget: AT-SPI read each second, each read bounded by 4 s
	( for i in $(seq 70); do
		timeout 4 python3 /rig-scripts/system-monitor/atspi_dump.py plasmashell "$P/poll.json" > /dev/null 2>&1
		if python3 /rig/atspi-texts.py "$P/poll.json" 2>/dev/null | grep -qF -- "${FAIL_TEXT:-The location service}"; then
			log "failure shown"; break
		fi
		sleep 1
	done ) &
	poller=$!
	# the shell asked once a second for 35 s; each call bounded by 3 s
	for i in $(seq 35); do
		t0=$EPOCHREALTIME
		if timeout 3 "$qdbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(1)' > /dev/null 2>&1; then r=ok; else r=FAILED; fi
		t1=$EPOCHREALTIME
		printf '%s %s %s\n' "$(date -u +%T.%3N)" "$r" "$(awk -v a="$t0" -v b="$t1" 'BEGIN { printf "%.3f", b - a }')" >> "$P/shell-calls.txt"
		[ "$i" = 5 ] && shot stall-5s
		[ "$i" = 8 ] && shot stall-8s
		sleep 1
	done
	wait_text failed "${FAIL_TEXT:-The location service}" 30
	wait "$poller"
	shot failed
	for i in $(seq 60); do [ -s /run/wx769/continued ] && break; sleep 0.5; done
	log "GeoClue continued: $(cat /run/wx769/continued 2>/dev/null)"
	sleep 2
	texts press; xy=$(center press "${TRY_LABEL:-Try Again}"); log "Try Again at $xy"; send "m:$xy" s:200 b:272
	wait_place 30
	sleep "${AFTER:-5}"
	texts after; shot after
	;;
esac
cp "$cfg" "$P/appletsrc.txt" 2>/dev/null
python3 /rig/weathercfg.py "$cfg" > "$P/weather-widgets.txt" 2>&1
kill "$fipid" 2>/dev/null
exit 0
