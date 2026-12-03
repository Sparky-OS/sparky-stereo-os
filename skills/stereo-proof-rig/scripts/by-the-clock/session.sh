#!/bin/bash
# session.sh: as the person, one fresh Plasma login (startplasma-wayland on a virtual 1920x1080 output, so the session's own
# autostart entries run, OpenRGB's among them), then the case's STEPS, one word each, in order (queue row 602):
#   wait:S  shot:NAME  sni:NAME  windows:NAME  sdk:NAME  proc:NAME  click:X,Y  rclick:X,Y  mclick:X,Y  move:X,Y  key:CODES
#   kill:openrgb  run:openrgb-server|openrgb-plain|lact-gui|coolercontrol|corectrl  until-sdk:S  until-gone:S
#   mo:NAME (per plasmashell: its PID, the Lights entry's mapped libraries and catalogue: the language it really took;
#   an English session maps no catalogue of the entry, so the libraries show the entry was loaded at all)
#   sniact:ID  snimenu:ID:LABEL (a label without spaces; _ stands for a space)
# Env: CASE, RIG, LOGIN_LANG, STEPS, FIXTURE (OpenRGB.json and profiles/ for the person), SDK (the SDK instrument),
#      NO_DEVICES=1 (an empty OpenRGB.json in place of the fixture: OpenRGB finds no lights).
set -uo pipefail
export HOME=/home/person
find "$HOME" -mindepth 1 -delete 2>/dev/null
mkdir -p "$HOME/.config" "$HOME/.local/share/kwin/scripts"
export XDG_RUNTIME_DIR=/tmp/r$$; mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
export LANG=$LOGIN_LANG LANGUAGE=${LOGIN_LANG%%.*}
# the language as System Settings writes it, so the session takes it whatever startplasma reads
printf '[Formats]\nLANG=%s\n\n[Translations]\nLANGUAGE=%s\n' "$LANG" "$LANGUAGE" > "$HOME/.config/plasma-localerc"
if [ "${NO_DEVICES:-}" = 1 ]; then
	# a computer without lights: no simulated devices and no profiles; the container has no I2C, HID or USB device either
	mkdir -p "$HOME/.config/OpenRGB"; printf '{}\n' > "$HOME/.config/OpenRGB/OpenRGB.json"
elif [ -n "${FIXTURE:-}" ]; then mkdir -p "$HOME/.config/OpenRGB"; cp -a "$FIXTURE"/. "$HOME/.config/OpenRGB/"; fi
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
FI=$XDG_RUNTIME_DIR/fi/fakeinput
echo "login $(date +%s.%N)" > "$CASE/marks.txt"
setsid startplasma-wayland > "$CASE/session.log" 2>&1 & sp=$!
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
		sdk:*) python3 "$SDK" state > "$CASE/$arg.json" 2> "$CASE/$arg.err" || echo '{"reachable": false}' > "$CASE/$arg.json" ;;
		proc:*) ps -eo pid,user,comm,args > "$CASE/$arg.txt" ;;
		mo:*) for p in $(mypids plasmashell); do echo "plasmashell:$p"; grep -o -e '/[^ ]*sparky\.stereo\.lights\.mo' -e '/[^ ]*org\.sparky\.stereo\.lights\.so' -e '/[^ ]*libsparkystereolightsqml\.so' /proc/$p/maps | sort -u; done > "$CASE/$arg.txt" ;;
		click:*) "$FI" m:$arg s:400 b:272 s:1500 >> "$CASE/fakeinput.txt" 2>&1 ;;
		rclick:*) "$FI" m:$arg s:400 b:273 s:1500 >> "$CASE/fakeinput.txt" 2>&1 ;;
		mclick:*) "$FI" m:$arg s:400 b:274 s:1500 >> "$CASE/fakeinput.txt" 2>&1 ;;
		move:*) "$FI" m:$arg s:800 >> "$CASE/fakeinput.txt" 2>&1 ;;
		key:*) "$FI" k:$arg s:800 >> "$CASE/fakeinput.txt" 2>&1 ;;
		kill:openrgb) for p in $(mypids openrgb); do kill "$p"; done; sleep 2 ;;
		run:openrgb-server) setsid openrgb --startminimized --server > "$CASE/openrgb-run.log" 2>&1 & ;;
		run:openrgb-plain) setsid openrgb --startminimized > "$CASE/openrgb-run.log" 2>&1 & ;;
		run:lact-gui) setsid lact gui > "$CASE/lact-gui.log" 2>&1 & ;;
		run:coolercontrol) setsid coolercontrol > "$CASE/coolercontrol.log" 2>&1 & ;;
		run:corectrl) setsid corectrl > "$CASE/corectrl.log" 2>&1 & ;;
		until-sdk:*) for i in $(seq $((arg * 2))); do python3 "$SDK" state 2>/dev/null | grep -q '"leds"' && break; sleep 0.5; done ;;
		until-gone:*) for i in $(seq $((arg * 2))); do [ -z "$(mypids openrgb)" ] && break; sleep 0.5; done ;;
		sniact:*) python3 "$RIG/sni.py" activate "$arg" >> "$CASE/sni-actions.txt" 2>&1; sleep 2 ;;
		snimenu:*) id=${arg%%:*}; label=${arg#*:}; python3 "$RIG/sni.py" menu "$id" "${label//_/ }" >> "$CASE/sni-actions.txt" 2>&1; sleep 2 ;;
		*) echo "unknown step $step" >> "$CASE/marks.txt" ;;
	esac
done
ps -eo pid,user,comm,args > "$CASE/processes.txt"
for p in $(mypids openrgb) $(mypids lact) $(mypids coolercontrol) $(mypids corectrl); do kill "$p" 2>/dev/null; done
sleep 1
kill -TERM $sp; sleep 3
IN
export CASE RIG STEPS SDK
dbus-run-session -- bash "$XDG_RUNTIME_DIR/inner.sh"
status=$?
cp "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$CASE/appletsrc" 2>/dev/null
cp "$HOME/.config/sparkystereolightsrc" "$CASE/" 2>/dev/null
cp "$HOME/.config/OpenRGB/OpenRGB.json" "$CASE/OpenRGB.json.after" 2>/dev/null
rm -rf "$XDG_RUNTIME_DIR"
exit "$status"
