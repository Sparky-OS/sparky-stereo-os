#!/bin/sh
# One row in the row 687 guest's chroot (adapted from row 688's; installed as /rows/row.sh by make-initramfs.sh): Stereo KWin on the VKMS device, the colour chart client
# fullscreen, the scanout grabbed in 16 bits per channel for each colour intensity, and KWin's processor time.
#   kernel line: row=NAME [edids=valid] [step=chart|load] [mode=2d|fp|sbs|anaglyph|rows] [src=srgb|edid|icc]
#   [tradeoff=accuracy|efficiency] [values=1,0.5,1.5] (chart: one KWin start per value, a fresh session each)
#   [value=1.5] (load)
row=$1
cmdline=$2
get() { for w in $cmdline; do case $w in "$1"=*) echo "${w#*=}" ;; esac; done; }
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LANG=C.UTF-8 LC_ALL=C.UTF-8
export HOME=/tmp/out/home/$row XDG_RUNTIME_DIR=/run/user/0 KWIN_DRM_DEVICES=/dev/dri/card0
export QT_LOGGING_RULES="kwin_*.debug=false"
export DRM_GRAB_DEEP=1
out=/tmp/out/rows/$row
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$out"
chmod 700 "$XDG_RUNTIME_DIR"
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    dpkg-query -W kwin-wayland > "$out/version.txt" 2>&1
    sha256sum /usr/lib/x86_64-linux-gnu/libkwin.so.6.7.4 /usr/bin/kwin_wayland >> "$out/version.txt" 2>&1
    exec dbus-run-session -- sh /tmp/rig/row.sh "$row" "$cmdline"
fi
echo "R|version|$(head -1 "$out/version.txt")|libkwin $(sed -n 2p "$out/version.txt" | cut -c1-16)"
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
    sed 's/\x1b\[[0-9;]*m//g' "$out/doctor-$1.txt" | awk -v t="$1" '/^Output:/ {n=$3} /Color profile source:|Color power preference:|Geometry:/ {sub(/^[ \t]+/, ""); printf "R|doctor|%s|%s|%s\n", t, n, $0}'
    cp "$HOME/.config/kwinoutputconfig.json" "$out/config-$1.json" 2>/dev/null
    grep -o '"colorIntensity": [0-9.e-]*' "$out/config-$1.json" 2>/dev/null | head -2 | tr '\n' ' ' | sed "s/^/R|config|$1|/"
    echo
}
modeid() { # modeid TAG: the id of the 1920x1080 mode with that 3D tag (24 Hz for frame packing)
    sed 's/\x1b\[[0-9;]*m//g' "$out/doctor-setup.txt" | awk '/^Output:/ {on = ($3 == "HDMI-A-1")} on && /Modes:/ {print}' |
        grep -o "[0-9]*:1920x1080@$1" | head -1 | cut -d: -f1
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
    cp /tmp/b.txt "$out/grab-$1.txt"
    echo "R|grab|$1|$(grep '^fb ' /tmp/b.txt)|after $((t + 1)) pairs"
}
set_intensity() {
    if grep -q '"colorIntensity"' "$HOME/.config/kwinoutputconfig.json"; then
        sed -i "s/\"colorIntensity\": [0-9.e-]*/\"colorIntensity\": $1/" "$HOME/.config/kwinoutputconfig.json"
    else
        # a KWin that does not know the key (the published one): nothing to set
        echo "R|intensity|no colorIntensity key in the configuration"
    fi
}
# the first start: the setup of the row, then saved
start_kwin setup
kscreen-doctor -o > "$out/doctor-setup.txt" 2>&1
case $(get tradeoff) in
efficiency) kscreen-doctor output.HDMI-A-1.colorPowerTradeoff.preferEfficiency > "$out/set-tradeoff.txt" 2>&1 ;;
esac
case $(get src) in
edid) kscreen-doctor output.HDMI-A-1.colorProfileSource.EDID > "$out/set-src.txt" 2>&1 ;;
srgb) kscreen-doctor output.HDMI-A-1.colorProfileSource.sRGB > "$out/set-src.txt" 2>&1 ;;
icc) kscreen-doctor output.HDMI-A-1.iccprofile./tmp/rig/framework13.icc output.HDMI-A-1.colorProfileSource.ICC > "$out/set-src.txt" 2>&1 ;;
esac
case $(get mode) in
fp) id=$(modeid '24.00(3D-FP)'); kscreen-doctor output.HDMI-A-1.mode.$id > "$out/set-mode.txt" 2>&1; echo "R|set|fp|id $id|exit $?" ;;
sbs) id=$(modeid '60.00(3D-SBS)'); kscreen-doctor output.HDMI-A-1.mode.$id > "$out/set-mode.txt" 2>&1; echo "R|set|sbs|id $id|exit $?" ;;
anaglyph)
    kscreen-doctor output.HDMI-A-1.anaglyph.enable > "$out/set-anaglyph.txt" 2>&1
    sleep 2
    kscreen-doctor -o > "$out/doctor-setup.txt" 2>&1
    # the anaglyph twins are listed as virtual 3D modes by their layout: 5 anaglyph for CRT screens, 6 for modern ones
    id=$(sed 's/\x1b\[[0-9;]*m//g' "$out/doctor-setup.txt" | awk '/^Output:/ {on = ($3 == "HDMI-A-1")} on && /Modes:/ {print}' | grep -o '[0-9]*:1920x1080@60.00(virtual-3D:6)' | head -1 | cut -d: -f1)
    kscreen-doctor output.HDMI-A-1.mode.$id > "$out/set-mode.txt" 2>&1; echo "R|set|anaglyph|id $id|exit $?"
    ;;
rows)
    # the other stereo formats: rows, left eye first (layout 7), through stereopattern.frag
    kscreen-doctor output.HDMI-A-1.otherStereoFormats.enable > "$out/set-other.txt" 2>&1
    sleep 2
    kscreen-doctor -o > "$out/doctor-setup.txt" 2>&1
    id=$(sed 's/\x1b\[[0-9;]*m//g' "$out/doctor-setup.txt" | awk '/^Output:/ {on = ($3 == "HDMI-A-1")} on && /Modes:/ {print}' | grep -o '[0-9]*:1920x1080@60.00(virtual-3D:7)' | head -1 | cut -d: -f1)
    kscreen-doctor output.HDMI-A-1.mode.$id > "$out/set-mode.txt" 2>&1; echo "R|set|rows|id $id|exit $?"
    ;;
esac
sleep 2
doctor setup
stop_kwin
case $(get step) in
chart)
    values=$(get values)
    [ -n "$values" ] || values=1,0.5,1.5
    for v in $(echo $values | tr , ' '); do
        set_intensity "$v"
        start_kwin "i$v"
        doctor "i$v"
        CHART=/tmp/rig/chart-1920x1080.xb48 HOLD_SECONDS=60 /tmp/rig/colour-chart > "$out/client-$v.log" 2>&1 &
        cp=$!
        sleep 6
        grab "chart-$v"
        kill $cp 2>/dev/null; wait $cp 2>/dev/null
        stop_kwin
    done
    ;;
load)
    # KWin's processor time for the same work: the client changes the whole picture at every frame callback
    v=$(get value)
    [ -n "$v" ] && set_intensity "$v"
    start_kwin load
    doctor load
    dbus-send --session --print-reply --dest=org.kde.KWin /KWin org.kde.KWin.supportInformation > "$out/support.txt" 2>&1
    grep -m3 -i 'OpenGL renderer string\|OpenGL version string\|Compositing Type' "$out/support.txt" | sed 's/^ *//; s/^/R|gl|/'
    KWIN_PID=$kp WARMUP_SECONDS=3 MEASURE_SECONDS=20 /tmp/rig/redraw-2d > "$out/measure.txt" 2>&1
    echo "R|measure-exit|$?"
    grep '^R|' "$out/measure.txt"
    stop_kwin
    ;;
esac
grep -h -i 'shadow\|intensity\|failed\|error' "$out"/kwin-*.log 2>/dev/null | sort | uniq -c | sort -rn | head -8 | sed 's/^/R|kwinlog|/'
