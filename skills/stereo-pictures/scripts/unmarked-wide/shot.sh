#!/bin/sh
# Inside the rig, under dbus-run-session (shots.sh starts it): shot.sh OUT KIND W H [OUTPUTS [EDITOR_FILE]]: one screenshot of a plain 2D Stereo KWin session
# for the flat set of row 1311. KIND is desktop (plasmashell with its wallpaper and panel), editor (Kate with EDITOR_FILE from /src, default picture.cpp),
# files (Dolphin's icons over /usr/share/doc, a thousand folders), details (the same folder in Dolphin's details view),
# apps (Dolphin's icons over the applications' menu entries, each its own icon), pictures (Dolphin with previews over a
# folder of pictures, the flat set mounted at /sets), terminal (Konsole, its default dark colours, a long listing) or twodesk (two
# outputs side by side, plasmashell on both, Dolphin on the first); kactivitymanagerd is started by its path before plasmashell,
# since the session bus would start it without the Wayland environment (it then aborts on xcb). The capture is KWin's own ScreenShot2 (the active
# screen, or the whole workspace for two outputs), written as OUT/KIND-WxH.png, unmarked.
set -u
out=$1 kind=$2 w=$3 h=$4 n=${5:-1} file=${6:-picture.cpp}
export XDG_RUNTIME_DIR=/tmp/xdg-$(id -u); mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
export KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1
export XDG_CONFIG_HOME=$HOME/.config XDG_DATA_HOME=$HOME/.local/share XDG_CACHE_HOME=$HOME/.cache XDG_STATE_HOME=$HOME/.local/state
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME"
kwin_wayland --virtual --socket=sub --width "$w" --height "$h" --output-count "$n" >"$out/$kind-${w}x$h.kwin.log" 2>&1 &
i=0; while [ ! -S "$XDG_RUNTIME_DIR/sub" ] && [ $i -lt 60 ]; do sleep 0.5; i=$((i+1)); done
[ -S "$XDG_RUNTIME_DIR/sub" ] || { echo "kwin did not start"; exit 3; }
export WAYLAND_DISPLAY=sub QT_QPA_PLATFORM=wayland XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 QT_QPA_PLATFORMTHEME=kde
sleep 2
max() { python3 /scripts/kwin_script.py "$out/kwin.log" 'var l=workspace.windowList();for(var i=0;i<l.length;i++){if(l[i].normalWindow){l[i].setMaximize(true,true);}}'; }
case $kind in
desktop|twodesk)
	/usr/lib/x86_64-linux-gnu/libexec/kactivitymanagerd >"$out/$kind-${w}x$h.kam.log" 2>&1 &
	sleep 2
	plasmashell --no-respawn >"$out/$kind-${w}x$h.plasma.log" 2>&1 &
	sleep 25
	if [ "$kind" = twodesk ]; then
		dolphin --new-window /usr/share/doc >"$out/$kind.prog.log" 2>&1 &
		sleep 12
		python3 /scripts/kwin_script.py "$out/kwin.log" 'var l=workspace.windowList();for(var i=0;i<l.length;i++){if(l[i].normalWindow){l[i].frameGeometry={x:60,y:60,width:'"$((w * 2 / 3))"',height:'"$((h * 3 / 4))"'};}}'
		sleep 3
	fi ;;
editor)
	cp "/src/$file" "$HOME/$file"
	kate -n "$HOME/$file" >"$out/$kind.prog.log" 2>&1 &
	sleep 14; max; sleep 4 ;;
files|details|apps|pictures)
	mkdir -p "$XDG_DATA_HOME/dolphin/view_properties/global"
	printf '[General]\nGlobalViewProps=true\n' > "$XDG_CONFIG_HOME/dolphinrc"
	mode=0; [ "$kind" = details ] && mode=1
	printf '[Dolphin]\nVersion=4\nViewMode=%s\nPreviewsShown=true\n' "$mode" > "$XDG_DATA_HOME/dolphin/view_properties/global/.directory"
	folder=/usr/share/doc
	[ "$kind" = apps ] && folder=/usr/share/applications
	[ "$kind" = pictures ] && folder=/sets/flat
	dolphin --new-window "$folder" >"$out/$kind.prog.log" 2>&1 &
	sleep 14; max; sleep 12 ;;
terminal)
	konsole --hide-menubar -e sh -c 'ls -l --color=always /usr/bin | head -400; cat /etc/os-release; sleep 300' >"$out/$kind.prog.log" 2>&1 &
	sleep 10; max; sleep 4 ;;
esac
if [ "$n" -gt 1 ]; then
	# the whole workspace: every output side by side, as a person's two-monitor screenshot
	python3 - "$out/$kind-$((w * n))x$h.png" >"$out/$kind.capture.json" 2>"$out/$kind.capture.err" <<'EOF'
import json, sys
sys.path.insert(0, '/scripts')
from capture import capture
from PIL import Image
info, px = capture('CaptureWorkspace')
Image.fromarray(px, 'RGB').save(sys.argv[1])
print(json.dumps({k: (v if isinstance(v, (int, float, str, bool)) else str(v)) for k, v in info.items()}))
EOF
else
	python3 /scripts/capture.py "$out/$kind-${w}x$h.png" >"$out/$kind-${w}x$h.capture.json" 2>"$out/$kind-${w}x$h.capture.err"
fi
echo "$kind ${w}x$h outputs $n: $(ls "$out" | grep -c "^$kind-.*x$h.png") picture"
