#!/bin/sh
# Display Settings in the ci687 guest (row 687 milestone 2), on the installed packages of the root: Stereo KWin on the VKMS
# device, kcmshell6 kcm_kscreen with the page's own reporter preloaded (kcm-page-report.so), driven through KWin's fake
# input as a person does.
#   kernel line: row=NAME step=page edids=zeros|valid [src=edid] [langs=en,pl,...] [set=150] [pre=PERCENT]
#   langs: the page opened in a session of each language, its rows and tooltips read back from the page itself and the
#   screen grabbed; set: the colour intensity typed into the page's spin box and applied, then the chart grabbed, KWin
#   restarted and the chart grabbed again; pre: kscreen-doctor's colorIntensity before the page opens.
row=$1
cmdline=$2
get() { for w in $cmdline; do case $w in "$1"=*) echo "${w#*=}" ;; esac; done; }
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LANG=C.UTF-8
export HOME=/tmp/out/home/$row XDG_RUNTIME_DIR=/run/user/0 KWIN_DRM_DEVICES=/dev/dri/card0 DRM_GRAB_DEEP=1
export QT_LOGGING_RULES="kwin_*.debug=false" KWIN_WAYLAND_NO_PERMISSION_CHECKS=1
export XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_SESSION_TYPE=wayland
out=/tmp/out/rows/$row
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$out"
chmod 700 "$XDG_RUNTIME_DIR"
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    dpkg-query -W kwin-wayland kscreen libkf6screen8 > "$out/version.txt" 2>&1
    exec dbus-run-session -- sh /tmp/rig/page.sh "$row" "$cmdline"
fi
echo "R|version|$(tr '\t\n' '  ' < "$out/version.txt")"
start_kwin() {
    kwin_wayland --drm --socket=wl-row --no-lockscreen --no-global-shortcuts --no-kactivities > "$out/kwin-$1.log" 2>&1 &
    kp=$!
    i=0
    while [ $i -lt 120 ] && [ ! -S "$XDG_RUNTIME_DIR/wl-row" ]; do sleep 0.5; i=$((i + 1)); done
    export WAYLAND_DISPLAY=wl-row
    sleep 5
    echo "R|kwin|$1|socket after $i half seconds"
}
stop_kwin() {
    kill $kp
    wait $kp 2>/dev/null
    rm -f "$XDG_RUNTIME_DIR/wl-row" "$XDG_RUNTIME_DIR/wl-row.lock"
}
doctor() {
    kscreen-doctor -o > "$out/doctor-$1.txt" 2>&1
    sed 's/\x1b\[[0-9;]*m//g' "$out/doctor-$1.txt" | awk -v t="$1" '/^Output:/ {n=$3} /Color intensity:|Color profile source:|SDR gamut wideness/ {sub(/^[ \t]+/, ""); printf "R|doctor|%s|%s|%s\n", t, n, $0}'
    cp "$HOME/.config/kwinoutputconfig.json" "$out/config-$1.json" 2>/dev/null
    grep -o '"colorIntensity": [0-9.e-]*' "$out/config-$1.json" 2>/dev/null | head -2 | tr '\n' ' ' | sed "s/^/R|config|$1|/"
    echo
}
grab() { # grab TAG: the frame once two grabs a second apart are the same
    t=0
    cid=$(cat /sys/class/drm/card0-HDMI-A-1/connector_id 2>/dev/null)
    while [ $t -lt 10 ]; do
        /tmp/rig/drm-grab /dev/dri/card0 /tmp/a.ppm $cid > /tmp/a.txt 2>&1
        sleep 1
        /tmp/rig/drm-grab /dev/dri/card0 /tmp/b.ppm $cid > /tmp/b.txt 2>&1
        cmp -s /tmp/a.ppm /tmp/b.ppm && break
        t=$((t + 1))
    done
    cp /tmp/b.ppm "$out/$1.ppm"
    echo "R|grab|$1|$(grep '^fb ' /tmp/b.txt)|after $((t + 1)) pairs"
}
kwin_js() { # kwin_js NAME FILE: load a KWin script and run it once
    id=$(dbus-send --session --print-reply --dest=org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript string:"$2" string:"$1" | awk '/int32/ {print $2}')
    dbus-send --session --print-reply --dest=org.kde.KWin /Scripting/Script$id org.kde.kwin.Script.run > /dev/null 2>&1
    sleep 1
    dbus-send --session --print-reply --dest=org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript string:"$1" > /dev/null 2>&1
}
cat > /tmp/fill.js <<'JS'
for (const w of workspace.windowList()) {
    if (w.resourceClass == "kcm_kscreen" || w.resourceClass == "kcmshell6") {
        w.noBorder = true;
        w.frameGeometry = {x: 0, y: 0, width: 1920, height: 1080};
    }
}
JS
fake() { /tmp/rig/fakeinput "$@" > /dev/null 2>&1; }
read_row() { python3 /tmp/rig/page_read.py row "$1" "$2"; }
# open_page LANG TAG: the page in a session of LANG, filling the screen, scrolled until the colour intensity row (or, on a
# build without it, Brightness) shows; its report copied to report-TAG.json
open_page() {
    lang=$1
    case $lang in en) loc=en_US ;; pl) loc=pl_PL ;; fr) loc=fr_FR ;; de) loc=de_DE ;; es) loc=es_ES ;; ja) loc=ja_JP ;; ko) loc=ko_KR ;; *) loc=$lang ;; esac
    rm -f /tmp/report.json
    LANGUAGE=$lang LANG=$loc.UTF-8 LC_ALL=$loc.UTF-8 QT_QPA_PLATFORM=wayland KCM_PAGE_REPORT=/tmp/report.json \
        LD_PRELOAD=/tmp/rig/kcm-page-report.so kcmshell6 kcm_kscreen > "$out/kcmshell-$2.log" 2>&1 &
    pp=$!
    i=0
    while [ $i -lt 60 ] && [ ! -s /tmp/report.json ]; do sleep 0.5; i=$((i + 1)); done
    sleep 3
    kwin_js fill /tmp/fill.js
    sleep 2
    # the row sits below Brightness: scroll the page down until the spin box of 0 to 200 shows
    n=0
    while [ $n -lt 25 ]; do
        python3 -c "
import json,sys; d=json.load(open('/tmp/report.json'))
sys.exit(0 if any(i.get('to')==200 and 'Spin' in i['cls'] for i in d['items']) else 1)" 2>/dev/null && break
        fake m:1500,600 w:15 w:15 w:15 s:300
        sleep 0.6
        n=$((n + 1))
    done
    sleep 1
    cp /tmp/report.json "$out/report-$2.json"
    echo "R|page|$2|opened after $i half seconds, scrolled $n times"
}
close_page() {
    at=$(python3 /tmp/rig/page_read.py button /tmp/report.json 0)
    if [ -n "$at" ]; then fake m:$at s:200 b:272; else kill $pp; fi
    sleep 2
    kill $pp 2>/dev/null
    wait $pp 2>/dev/null
}
start_kwin setup
case $(get src) in
edid) kscreen-doctor output.HDMI-A-1.colorProfileSource.EDID > "$out/set-src.txt" 2>&1; echo "R|set|src|edid|exit $?" ;;
esac
pre=$(get pre)
[ -n "$pre" ] && { kscreen-doctor output.HDMI-A-1.colorIntensity.$pre > "$out/set-pre.txt" 2>&1; echo "R|set|pre|$pre|exit $?"; }
sleep 2
doctor setup
for lang in $(get langs | tr , ' '); do
    open_page $lang $lang
    r=$(read_row "$out/report-$lang.json" "$(python3 - "$lang" <<'PY'
import gettext, sys
lang = sys.argv[1]
t = gettext.translation('kcm_kscreen', '/usr/share/locale', languages=[lang], fallback=True)
print(t.pgettext('@label', 'Color intensity:'))
PY
)")
    echo "R|page|$lang|intensity row|$r"
    s=$(read_row "$out/report-$lang.json" "$(python3 - "$lang" <<'PY'
import gettext, sys
t = gettext.translation('kcm_kscreen', '/usr/share/locale', languages=[sys.argv[1]], fallback=True)
print(t.pgettext("@label how far sRGB content is stretched towards the screen's own colors", 'Stretch sRGB colors:'))
PY
)")
    echo "R|page|$lang|stretch row|$s"
    python3 /tmp/rig/page_read.py labels "$out/report-$lang.json" | tr '\n' '|' | sed "s/^/R|page|$lang|labels|/"
    echo
    grab page-$lang
    close_page
done
set=$(get set)
if [ -n "$set" ]; then
    open_page en set
    r=$(read_row "$out/report-set.json" "Color intensity:")
    echo "R|page|set|before|$r"
    spin=$(echo "$r" | python3 -c "import json,sys; r=json.load(sys.stdin)['spin']['rect']; print('%d,%d' % (r[0]+r[2]//2, r[1]+r[3]//2))")
    # the spin box's text: select it all and type the new percentage, then Enter (evdev: 29 Ctrl, 30 A, 2..11 digits, 28 Enter)
    keys=$(python3 -c "import sys; print(' '.join('k:%d s:100' % (11 if c == '0' else int(c) + 1) for c in sys.argv[1]))" "$set")
    fake m:$spin s:200 b:272 s:300 k:29+30 s:200 $keys s:200 k:28
    sleep 2
    cp /tmp/report.json "$out/report-set-typed.json"
    echo "R|page|set|typed|$(read_row "$out/report-set-typed.json" "Color intensity:")"
    apply=$(python3 /tmp/rig/page_read.py button /tmp/report.json 8)
    echo "R|page|set|apply at|$apply"
    [ -n "$apply" ] && fake m:$apply s:200 b:272
    sleep 4
    doctor applied
    close_page
    CHART=/tmp/rig/chart-1920x1080.xb48 HOLD_SECONDS=60 /tmp/rig/colour-chart > "$out/client-applied.log" 2>&1 &
    cp=$!
    sleep 6
    grab chart-applied
    kill $cp 2>/dev/null; wait $cp 2>/dev/null
    stop_kwin
    start_kwin restarted
    doctor restarted
    CHART=/tmp/rig/chart-1920x1080.xb48 HOLD_SECONDS=60 /tmp/rig/colour-chart > "$out/client-restarted.log" 2>&1 &
    cp=$!
    sleep 6
    grab chart-restarted
    kill $cp 2>/dev/null; wait $cp 2>/dev/null
fi
stop_kwin
grep -h -i 'intensity\|failed\|error' "$out"/kwin-*.log "$out"/kcmshell-*.log 2>/dev/null | sort | uniq -c | sort -rn | head -8 | sed 's/^/R|log|/'
