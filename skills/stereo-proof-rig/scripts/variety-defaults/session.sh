#!/bin/bash
# session.sh: inside the Variety rig image, as the person: a new account made from /etc/skel as useradd -m makes it (or
# SEED_HOME, an account made earlier), USER_SETUP, one Plasma login on a virtual output drawn by Mesa's software renderer
# (no graphics card), the stand-in NetworkManager on a private system bus (METERED_AT_START), the counting proxy as the
# only way out (HTTP_PROXY, HTTPS_PROXY), a monitor of every Notify call, then the steps of SCENARIO (a file of /lane,
# sourced here). Env: CASE, SCENARIO, LOGIN_LANG, METERED_AT_START (metered | unmetered), SEED_HOME, USER_SETUP, W, H.
set -uo pipefail
: "${CASE:?}" "${SCENARIO:?}"
export HOME=/home/person
find "$HOME" -mindepth 1 -delete 2>/dev/null
if [ -n "${SEED_HOME:-}" ]; then cp -a "$SEED_HOME"/. "$HOME"/; else cp -a /etc/skel/. "$HOME"/; fi
ls -la "$HOME/.config/autostart" > "$CASE/autostart-before.txt" 2>&1
mkdir -p "$HOME/.config" "$HOME/.local/share/kwin/scripts"
export XDG_RUNTIME_DIR=/tmp/r$$; mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
LOGIN_LANG=${LOGIN_LANG:-C.UTF-8}
export LANG=$LOGIN_LANG LANGUAGE=${LOGIN_LANG%%.*}
[ "$LOGIN_LANG" = C.UTF-8 ] && unset LANGUAGE
W=${W:-1920}; H=${H:-1080}; export W H
[ -n "${USER_SETUP:-}" ] && bash "$USER_SETUP" > "$CASE/user-setup.log" 2>&1
# STEREO_OUTPUT: the screen saved in its 3D twin before the login (stereo-output.sh), as a person sets it in Display Settings
# OUTPUTS=2: two virtual outputs, the second saved disabled (outputs-setup.sh), so a row can add it while the session runs
OUTPUTS=${OUTPUTS:-1}
if [ "$OUTPUTS" = 2 ]; then
	dbus-run-session -- bash /lane/outputs-setup.sh > "$CASE/outputs-setup.log" 2>&1
	[ -n "${STEREO_OUTPUT:-}" ] && export KWIN_VIRTUAL_STEREO_MODES=1
elif [ -n "${STEREO_OUTPUT:-}" ]; then
	dbus-run-session -- bash /lane/stereo-output.sh > "$CASE/stereo-output.log" 2>&1
	export KWIN_VIRTUAL_STEREO_MODES=1
fi
kwriteconfig6 --file kwinrc --group Plugins --key winlogEnabled true
kwriteconfig6 --file kscreenlockerrc --group Daemon --key Autolock false
kwriteconfig6 --file kscreenlockerrc --group Daemon --key Timeout 0
cp -r /lane/winlog "$HOME/.local/share/kwin/scripts/"
# the counting proxy: the rig has no network, every request a program makes goes here and is written down
: > "$CASE/proxy.log"
python3 -I /lane/proxy.py "$CASE/proxy.log" 3128 > "$CASE/proxy.err" 2>&1 & PROXY=$!
export http_proxy=http://127.0.0.1:3128 https_proxy=http://127.0.0.1:3128 HTTP_PROXY=http://127.0.0.1:3128 HTTPS_PROXY=http://127.0.0.1:3128 no_proxy= NO_PROXY=
# the stand-in NetworkManager on a private system bus (Connectivity and Metered, the properties GLib's monitor reads)
echo "${METERED_AT_START:-unmetered}" > "$XDG_RUNTIME_DIR/metered"
dbus-daemon --config-file=/usr/share/dbus-1/session.conf --address="unix:path=$XDG_RUNTIME_DIR/system_bus" --fork --print-pid > "$XDG_RUNTIME_DIR/system_bus.pid"
export DBUS_SYSTEM_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/system_bus"
python3 -I /lane/fake-nm.py "$XDG_RUNTIME_DIR/metered" > "$CASE/fake-nm.log" 2>&1 & NM=$!
for i in $(seq 50); do busctl --address="$DBUS_SYSTEM_BUS_ADDRESS" status org.freedesktop.NetworkManager > /dev/null 2>&1 && break; sleep 0.2; done
mkdir -p "$XDG_RUNTIME_DIR/shim"
# KWin on the virtual output; with RENDER_NODE it composites on that node (ScreenShot2 needs it), while every other
# program of the session keeps Mesa's software renderer
printf '#!/bin/sh\n%sexec /usr/bin/kwin_wayland "$@" --virtual --output-count %s --width %s --height %s\n' \
	"${RENDER_NODE:+unset LIBGL_ALWAYS_SOFTWARE; }" "$OUTPUTS" "$W" "$H" > "$XDG_RUNTIME_DIR/shim/kwin_wayland"
chmod +x "$XDG_RUNTIME_DIR/shim/kwin_wayland"
export PATH=$XDG_RUNTIME_DIR/shim:$PATH LIBGL_ALWAYS_SOFTWARE=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1
export QT_LINUX_ACCESSIBILITY_ALWAYS_ON=1
cat > "$XDG_RUNTIME_DIR/inner.sh" <<'IN'
set -u
mark() { echo "$(date +%s.%N) $*" >> "$CASE/marks.txt"; }
owner() { gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.GetNameOwner "$1" 2>/dev/null | tr -d "(',)"; }
wait_for() { local i; for i in $(seq "$2"); do eval "$1" && return 0; sleep 1; done; return 1; }
# a program started as from the menu: in plasmashell's own environment (XDG_CURRENT_DESKTOP, WAYLAND_DISPLAY, ...),
# never in this script's, which a session's programs do not have
session_run() { local sp; sp=$(pgrep -u "$(id -u)" -x plasmashell | head -1); [ -n "$sp" ] || { "$@"; return; }
	( while IFS= read -r -d '' kv; do export "$kv"; done < "/proc/$sp/environ"; exec "$@" ); }
variety_pid() { pgrep -u "$(id -u)" -f 'python3.*/usr/bin/variety' | head -1; }
plasma_js() { gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript "$1" 2>&1; }
wallpapers() { plasma_js "for (let d of desktops()) { d.currentConfigGroup = Array('Wallpaper', d.wallpaperPlugin, 'General'); print(d.wallpaperPlugin + ' ' + d.readConfig('Image')); }"; }
notifies() { grep -c 'member=Notify' "$CASE/notifications.txt" 2>/dev/null || echo 0; }
variety_lines() { grep -c -v -E ' (CONNECT|GET|POST) [^ ]*(kde\.org|debian|sparky|localhost)' "$CASE/proxy.log" 2>/dev/null || echo 0; }
mark login
dbus-monitor --session "type='method_call',interface='org.freedesktop.Notifications',member='Notify'" > "$CASE/notifications.txt" 2>&1 & MON=$!
setsid startplasma-wayland > "$CASE/session.log" 2>&1 & SP=$!
wait_for '[ -n "$(owner org.kde.StatusNotifierWatcher)" ] && [ -n "$(owner org.kde.plasmashell)" ]' 120 && mark "plasma up" || mark "plasma NOT up"
sleep 3
. "/lane/$SCENARIO"
mark "scenario done"
kill "$MON" 2>/dev/null
p=$(variety_pid); [ -n "$p" ] && kill -TERM "$p"
kill -TERM "$SP"; sleep 3
IN
export CASE
status=0
dbus-run-session -- bash "$XDG_RUNTIME_DIR/inner.sh" || status=$?
grep -a 'WINLOG' "$CASE/session.log" > "$CASE/windows.txt" 2>/dev/null
cp "$HOME/.config/variety/variety.conf" "$CASE/variety.conf" 2>/dev/null
ls -la "$HOME/.config/autostart" > "$CASE/autostart-after.txt" 2>&1
ls -la "$HOME/.config/variety" > "$CASE/variety-folder.txt" 2>&1
kill "$PROXY" "$NM" 2>/dev/null
kill "$(head -1 "$XDG_RUNTIME_DIR/system_bus.pid")" 2>/dev/null
rm -rf "$XDG_RUNTIME_DIR"
exit "$status"
