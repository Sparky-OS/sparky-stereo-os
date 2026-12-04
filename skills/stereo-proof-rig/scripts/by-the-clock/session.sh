#!/bin/bash
# session.sh: as the person, one fresh Plasma login (startplasma-wayland on a virtual 1920x1080 output, so the session's own
# autostart entries run, OpenRGB's among them), then the case's STEPS, one word each, in order (queue row 602):
#   wait:S  shot:NAME  sni:NAME  windows:NAME  sdk:NAME  proc:NAME  click:X,Y  rclick:X,Y  mclick:X,Y  move:X,Y  key:CODES
#   kill:openrgb  run:openrgb-server|openrgb-plain|lact-gui|coolercontrol|corectrl  until-sdk:S  until-gone:S
#   reap:S (in the background for S seconds: every openrgb of the person is killed with SIGKILL as soon as it appears, each kill
#   into reap.txt: an OpenRGB that dies at start, before its server can answer)
#   mo:NAME (per plasmashell: its PID, the Lights entry's mapped libraries and catalogue: the language it really took;
#   an English session maps no catalogue of the entry, so the libraries show the entry was loaded at all)
#   sniact:ID  snimenu:ID:LABEL (a label without spaces; _ stands for a space)
#   measure:SECONDS (idle.py snapshots of plasmashell before and after, measure-0.json and measure-1.json)
#   animate:SECONDS:FPS (an SDK client changes every LED FPS times a second, in the background, as an effect does)
#   watch:SECONDS (in the background, every controller notice OpenRGB sends, into watch.txt: an act on the lights shows even
#   where OpenRGB reads them as black)
#   sdkset:RRGGBB  sdkload:PROFILE  sdksave:PROFILE  settings:NAME (OpenRGB's ProfileManager settings, read through its server)
#   sdkmode:DEVICE:MODE[:RRGGBB] (through OpenRGB's server, the device in that mode, its own colours set when given: what
#   choosing a mode in OpenRGB's window does; "_" for a space in the name)  sdklightsoff (what OpenRGB's own "Lights Off" does)
#   fx:NAME (the made-up devices' own state, asked on effect-device.py's port: what the lights show, apart from OpenRGB)
#   sdkrecord:NAME (OpenRGB's raw replies, controller data at protocol 6 and 4 and the profile list, into CASE/NAME: test fixtures)
#   keepcfg:NAME (the person's OpenRGB folder as it is now, profiles included: how a fixture's profiles are made by OpenRGB)
#   cfg:NAME (the entries' settings file as it is now)  kwrite:FILE:GROUP:KEY:VALUE  until-state:S (the entry's file has LastState)
#   lact:NAME (LACT's devices, stats and profiles, read through its socket by an independent client)
#   locate:ICON (where templates/ICON.png is on the panel now: a screenshot, locate.py, CASE/at-ICON.txt; the tray orders its
#   entries by their translated names, so a place depends on the language and on the entries shown)
#   at-click:ICON  at-rclick:ICON  at-mclick:ICON  at-move:ICON (at the place the last locate:ICON found; at-move holds the
#   pointer there for HOVER_MS, default 6000, in the background, so a tooltip stays for a shot taken meanwhile)
# Env: CASE, RIG, LOGIN_LANG, STEPS, FIXTURE (OpenRGB.json and profiles/ for the person), SDK (the SDK instrument),
#      NO_DEVICES=1 (an empty OpenRGB.json in place of the fixture: OpenRGB finds no lights), KEEP_HOME=1 (a later login of the
#      same account: its home as the last session left it), PRECONFIG (FILE:GROUP:KEY:VALUE;... written before the login).
#      EARLY (set:RRGGBB,watch:SECONDS: done as soon as OpenRGB's server lists its devices, before the session is ready),
#      SDK_PORT (the port of OpenRGB's own server for the instrument, when a stand-in sits on its usual one: case.sh OPENRGB_PORT).
#      FX_PORT (effect-device.py's port for fx:, default 6743).
set -uo pipefail
export HOME=/home/person
[ "${KEEP_HOME:-}" = 1 ] || find "$HOME" -mindepth 1 -delete 2>/dev/null
mkdir -p "$HOME/.config" "$HOME/.local/share/kwin/scripts"
export XDG_RUNTIME_DIR=/tmp/r$$; mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
export LANG=$LOGIN_LANG LANGUAGE=${LOGIN_LANG%%.*}
# the language as System Settings writes it, so the session takes it whatever startplasma reads
printf '[Formats]\nLANG=%s\n\n[Translations]\nLANGUAGE=%s\n' "$LANG" "$LANGUAGE" > "$HOME/.config/plasma-localerc"
if [ "${KEEP_HOME:-}" = 1 ]; then :
elif [ "${NO_DEVICES:-}" = 1 ]; then
	# a computer without lights: no simulated devices and no profiles; the container has no I2C, HID or USB device either
	mkdir -p "$HOME/.config/OpenRGB"; printf '{}\n' > "$HOME/.config/OpenRGB/OpenRGB.json"
elif [ -n "${FIXTURE:-}" ]; then mkdir -p "$HOME/.config/OpenRGB"; cp -a "$FIXTURE"/. "$HOME/.config/OpenRGB/"; fi
IFS=';' read -r -a pre <<< "${PRECONFIG:-}"
for item in "${pre[@]}"; do
	[ -n "$item" ] || continue
	IFS=: read -r file group key value <<< "$item"
	# an absolute FILE is any file of the person's, such as an autostart entry of their own: its folder may not exist yet
	case "$file" in /*) mkdir -p "${file%/*}" ;; esac
	kwriteconfig6 --file "$file" --group "$group" --key "$key" "$value"
done
kwriteconfig6 --file kscreenlockerrc --group Daemon --key Autolock false
kwriteconfig6 --file kscreenlockerrc --group Daemon --key Timeout 0
kwriteconfig6 --file kwinrc --group Plugins --key splashlogEnabled true
cp -r "$RIG/../login-splash/splashlog" "$HOME/.local/share/kwin/scripts/"
mkdir -p "$XDG_RUNTIME_DIR/shim" "$XDG_RUNTIME_DIR/fi"
sh "$RIG/../build-fakeinput.sh" "$XDG_RUNTIME_DIR/fi" > "$CASE/fakeinput-build.log" 2>&1
# KWin without the file capability it carries (the container adds none), on one virtual output
cat > "$XDG_RUNTIME_DIR/shim/kwin_wayland" <<'SH'
#!/bin/sh
exec /usr/local/lib/kwin-nocap/kwin_wayland "$@" --virtual --output-count 1 --width 1920 --height 1080
SH
chmod +x "$XDG_RUNTIME_DIR/shim/kwin_wayland"
export PATH=$XDG_RUNTIME_DIR/shim:$PATH KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1
export XDG_MENU_PREFIX=plasma- QT_LOGGING_RULES="kf.kio*=false"
cat > "$XDG_RUNTIME_DIR/inner.sh" <<'IN'
set -u
# the instrument's port (SDK_PORT, from the environment: an array is not inherited by this script)
SDKP=(); [ -z "${SDK_PORT:-}" ] || SDKP=(--port "$SDK_PORT")
FI=$XDG_RUNTIME_DIR/fi/fakeinput
echo "login $(date +%s.%N)" > "$CASE/marks.txt"
setsid startplasma-wayland > "$CASE/session.log" 2>&1 & sp=$!
if [ -n "${EARLY:-}" ]; then
	# as soon as OpenRGB's server lists its devices, long before the session is ready for the steps (the entry acts by then):
	# set:RRGGBB and watch:SECONDS, comma-separated, in order, as the steps of the same names
	(
		for i in $(seq 480); do python3 "$SDK" "${SDKP[@]}" state 2>/dev/null | grep -q '"leds"' && break; sleep 0.25; done
		echo "early-sdk $(date +%s.%N)" >> "$CASE/marks.txt"
		IFS=, read -r -a early <<< "$EARLY"
		for e in "${early[@]}"; do
			case "$e" in
			set:*) python3 "$SDK" "${SDKP[@]}" set "${e#set:}" >> "$CASE/sdk-acts.txt" 2>&1; echo "early-set $(date +%s.%N)" >> "$CASE/marks.txt" ;;
			watch:*) python3 "$SDK" "${SDKP[@]}" watch "${e#watch:}" > "$CASE/watch.txt" 2>&1 ;;
			esac
		done
	) &
fi
for i in $(seq 240); do grep -q 'SPLASHLOG.*ADDED plasmashell type=2 desktop=false dock=true' "$CASE/session.log" 2>/dev/null && break; sleep 0.25; done
echo "panel $(date +%s.%N)" >> "$CASE/marks.txt"
sleep 12
export WAYLAND_DISPLAY=wayland-0 QT_QPA_PLATFORM=wayland XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6
mypids() { for p in $(pgrep -x "$1"); do [ "$(stat -c %U /proc/$p)" = person ] && echo "$p"; done; }
for step in $STEPS; do
	arg=${step#*:}
	echo "step $step $(date +%s.%N)" >> "$CASE/marks.txt"
	case "$step" in
		wait:*) sleep "$arg" ;;
		shot:*) python3 "$RIG/../login-splash/shot.py" Virtual-0 "$CASE/$arg.png" >> "$CASE/shots.jsonl" 2>> "$CASE/shot-errors.txt" ;;
		sni:*) python3 "$RIG/sni.py" list > "$CASE/$arg.json" 2>> "$CASE/sni-errors.txt" ;;
		windows:*) python3 "$RIG/../kwin_windows.py" "$CASE/session.log" > "$CASE/$arg.json" 2>> "$CASE/windows-errors.txt" ;;
		sdk:*) python3 "$SDK" "${SDKP[@]}" state > "$CASE/$arg.json" 2> "$CASE/$arg.err" || echo '{"reachable": false}' > "$CASE/$arg.json" ;;
		proc:*) ps -eo pid,user,comm,args > "$CASE/$arg.txt" ;;
		mo:*) for p in $(mypids plasmashell); do echo "plasmashell:$p"; grep -o -e '/[^ ]*sparky\.stereo\.lights\.mo' -e '/[^ ]*org\.sparky\.stereo\.lights\.so' -e '/[^ ]*libsparkystereolightsqml\.so' /proc/$p/maps | sort -u; done > "$CASE/$arg.txt" ;;
		click:*) "$FI" m:$arg s:400 b:272 s:1500 >> "$CASE/fakeinput.txt" 2>&1 ;;
		rclick:*) "$FI" m:$arg s:400 b:273 s:1500 >> "$CASE/fakeinput.txt" 2>&1 ;;
		mclick:*) "$FI" m:$arg s:400 b:274 s:1500 >> "$CASE/fakeinput.txt" 2>&1 ;;
		move:*) "$FI" m:$arg s:800 >> "$CASE/fakeinput.txt" 2>&1 ;;
		key:*) "$FI" k:$arg s:800 >> "$CASE/fakeinput.txt" 2>&1 ;;
		kill:openrgb) for p in $(mypids openrgb); do kill "$p"; done; sleep 2 ;;
		reap:*) ( end=$(( $(date +%s) + arg )); while [ "$(date +%s)" -lt "$end" ]; do for p in $(mypids openrgb); do kill -KILL "$p" && echo "$p $(date +%s.%N)" >> "$CASE/reap.txt"; done; sleep 0.02; done ) & ;;
		run:openrgb-server) setsid openrgb --startminimized --server > "$CASE/openrgb-run.log" 2>&1 & ;;
		run:openrgb-plain) setsid openrgb --startminimized > "$CASE/openrgb-run.log" 2>&1 & ;;
		run:lact-gui) setsid lact gui > "$CASE/lact-gui.log" 2>&1 & ;;
		run:coolercontrol) setsid coolercontrol > "$CASE/coolercontrol.log" 2>&1 & ;;
		run:corectrl) setsid corectrl > "$CASE/corectrl.log" 2>&1 & ;;
		until-sdk:*) for i in $(seq $((arg * 2))); do python3 "$SDK" "${SDKP[@]}" state 2>/dev/null | grep -q '"leds"' && break; sleep 0.5; done ;;
		until-gone:*) for i in $(seq $((arg * 2))); do [ -z "$(mypids openrgb)" ] && break; sleep 0.5; done ;;
		sniact:*) python3 "$RIG/sni.py" activate "$arg" >> "$CASE/sni-actions.txt" 2>&1; sleep 2 ;;
		snimenu:*) id=${arg%%:*}; label=${arg#*:}; python3 "$RIG/sni.py" menu "$id" "${label//_/ }" >> "$CASE/sni-actions.txt" 2>&1; sleep 2 ;;
		measure:*) p=$(mypids plasmashell | head -1); python3 "$RIG/idle.py" snap "$p" "$CASE/measure-0.json"; sleep "$arg"; python3 "$RIG/idle.py" snap "$p" "$CASE/measure-1.json" ;;
		animate:*) setsid python3 "$SDK" "${SDKP[@]}" animate "${arg%%:*}" "${arg#*:}" > "$CASE/animate.txt" 2>&1 & ;;
		watch:*) setsid python3 "$SDK" "${SDKP[@]}" watch "$arg" > "$CASE/watch.txt" 2>&1 & ;;
		sdkset:*) python3 "$SDK" "${SDKP[@]}" set "$arg" >> "$CASE/sdk-acts.txt" 2>&1 ;;
		sdkload:*) python3 "$SDK" "${SDKP[@]}" load "$arg" >> "$CASE/sdk-acts.txt" 2>&1 ;;
		sdksave:*) python3 "$SDK" "${SDKP[@]}" save "$arg" >> "$CASE/sdk-acts.txt" 2>&1 ;;
		sdkmode:*) IFS=: read -r dev mode color <<< "$arg"; python3 "$SDK" "${SDKP[@]}" mode "$dev" "$mode" ${color:+"$color"} >> "$CASE/sdk-acts.txt" 2>&1 ;;
		sdklightsoff) python3 "$SDK" "${SDKP[@]}" lightsoff >> "$CASE/sdk-acts.txt" 2>&1 ;;
		sdkrecord:*) python3 "$SDK" "${SDKP[@]}" record "$CASE/$arg" >> "$CASE/sdk-acts.txt" 2>&1 ;;
		fx:*) python3 "$SDK" --port "${FX_PORT:-6743}" devices > "$CASE/$arg.json" 2> "$CASE/$arg.err" || echo '{"reachable": false}' > "$CASE/$arg.json" ;;
		keepcfg:*) cp -a "$HOME/.config/OpenRGB" "$CASE/$arg" ;;
		settings:*) python3 "$SDK" "${SDKP[@]}" settings > "$CASE/$arg.json" 2> "$CASE/$arg.err" ;;
		cfg:*) cp "$HOME/.config/sparkystereolightsrc" "$CASE/$arg.rc" 2>/dev/null || echo "(no file)" > "$CASE/$arg.rc" ;;
		kwrite:*) IFS=: read -r file group key value <<< "$arg"; kwriteconfig6 --file "$file" --group "$group" --key "$key" "$value" ;;
		until-state:*) for i in $(seq $((arg * 2))); do grep -q '^LastState=' "$HOME/.config/sparkystereolightsrc" 2>/dev/null && break; sleep 0.5; done ;;
		lact:*) python3 "$RIG/lact-read.py" > "$CASE/$arg.json" 2> "$CASE/$arg.err" ;;
		locate:*) python3 "$RIG/../login-splash/shot.py" Virtual-0 "$CASE/locate-$arg.png" >> "$CASE/shots.jsonl" 2>> "$CASE/shot-errors.txt"
			python3 "$RIG/locate.py" "$CASE/locate-$arg.png" "$RIG/templates/$arg.png" > "$CASE/at-$arg.txt" 2>&1 ||
				echo "locate $arg: nothing like it ($(cat "$CASE/at-$arg.txt"))" >> "$CASE/marks.txt" ;;
		at-*:*) act=${step%%:*}; act=${act#at-}; xy=$(cut -d' ' -f1 "$CASE/at-$arg.txt" 2>/dev/null)
			if [ -z "$xy" ]; then echo "no place for $arg" >> "$CASE/marks.txt"; continue; fi
			case "$act" in
				click) "$FI" m:"$xy" s:400 b:272 s:1500 ;;
				rclick) "$FI" m:"$xy" s:400 b:273 s:1500 ;;
				mclick) "$FI" m:"$xy" s:400 b:274 s:1500 ;;
				# KWin's fake pointer lives only while its client is connected: the hover (and a tooltip) ends when the tool
				# exits, so the tool stays in the background for HOVER_MS while the next steps (wait, shot) run
				move) "$FI" m:"$xy" s:"${HOVER_MS:-6000}" & ;;
			esac >> "$CASE/fakeinput.txt" 2>&1 ;;
		*) echo "unknown step $step" >> "$CASE/marks.txt" ;;
	esac
done
ps -eo pid,user,comm,args > "$CASE/processes.txt"
for p in $(mypids openrgb) $(mypids lact) $(mypids coolercontrol) $(mypids corectrl); do kill "$p" 2>/dev/null; done
sleep 1
kill -TERM $sp; sleep 3
IN
export CASE RIG STEPS SDK EARLY
dbus-run-session -- bash "$XDG_RUNTIME_DIR/inner.sh"
status=$?
cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$CASE/appletsrc" 2>/dev/null
cp "$HOME/.config/sparkystereolightsrc" "$CASE/" 2>/dev/null
cp "$HOME/.config/OpenRGB/OpenRGB.json" "$CASE/OpenRGB.json.after" 2>/dev/null
rm -rf "$XDG_RUNTIME_DIR"
exit "$status"
