# SPDX-License-Identifier: MIT
# scenarios.sh (row 1309, continuation 2): the rows of steps 2 to 6, sourced by session.sh after its hover round; each
# sc_NAME is one scenario, run in the order of SCENARIOS. They use session.sh's step, log, OUT, TOOLS, BIN, ps_pid and
# the entries in $XDG_RUNTIME_DIR/hover.txt ("SCREEN INDEX X Y", logical pixels).
# Env: WLC (the counter's folder, as KWIN2_ENV gave WLCOUNT_DIR), COUNT_N, COUNT_AT, COUNT_ENTRY, TEARDOWN_N, B2 (the
#      folder of output-frame with its burst mode and of the QML window), QML_KPW (a KPipeWire for the QML window).
WLC=${WLC:-$OUT/wlc}
B2=${B2:-$BIN}
case "${KWIN2_ENV:-}" in *WLCOUNT_DIR=*) mkdir -p "$WLC" ;; esac

cap() { # NAME SCREEN: one capture of an output (both eyes of a 3D one), as the hover round takes them
	python3 -I -c '
import json, sys
sys.path.insert(0, sys.argv[1]); import capture
from PIL import Image
info, px = capture.capture("CaptureScreen", (sys.argv[2],))
Image.fromarray(px, "RGB").save(sys.argv[3]); print(json.dumps({k: str(v) for k, v in info.items()}))' "$TOOLS" "Virtual-$2" "$OUT/$1.png" > "$OUT/$1.json" 2>> "$OUT/session.log"
	python3 -I "$TOOLS/kwin_windows.py" "$OUT/kwin.log" > "$OUT/$1-windows.json" 2>> "$OUT/session.log"
}
wlc() { # LABEL: every client's objects counted on the compositor's side (wlcount.so) into $WLC/count-LABEL.txt
	[ -d "$WLC" ] || return 0
	echo "$1" > "$WLC/trigger"
	for _ in $(seq 60); do [ -e "$WLC/trigger" ] || break; sleep 0.1; done
	log "count $1: $(grep -h 'comm plasmashell \(total\|wl_subsurface\|wl_registry\|wl_compositor\|wl_shm\|kde_stereo_content_v1\|wp_viewport\|wl_buffer\) ' "$WLC/count-$1.txt" 2> /dev/null | awk '{printf "%s=%s ", $5, $6}')"
}
smaps() { # LABEL: the layer buffers plasmashell maps (memfd kpipewire-stereo-layer), and its whole resident size
	python3 -I - "$ps_pid" "$1" >> "$OUT/smaps.txt" << 'PY'
import sys
pid, label = sys.argv[1], sys.argv[2]
rss = pss = n = 0; inside = False
for line in open("/proc/%s/smaps" % pid):
    f = line.split()
    if "-" in f[0] and len(f) >= 5 and all(c in "0123456789abcdef-" for c in f[0]):
        inside = "kpipewire-stereo-layer" in line
        n += inside
    elif inside and f[0] == "Rss:":
        rss += int(f[1])
    elif inside and f[0] == "Pss:":
        pss += int(f[1])
total = [l for l in open("/proc/%s/status" % pid) if l.startswith("VmRSS:")][0].split()[1]
print("%s layer_mappings %d layer_rss_kib %d layer_pss_kib %d plasmashell_rss_kib %s" % (label, n, rss, pss, total))
PY
	log "smaps $(tail -1 "$OUT/smaps.txt")"
}
entry() { awk -v s="$1" -v i="$2" '$1 == s && $2 == i { print $3 "," $4 }' "$XDG_RUNTIME_DIR/hover.txt"; }
hover() { step "m:$(entry "$1" "$2")"; }
away() { step "m:900,300"; }
burst() { # NAME FRAMES CROP: consecutive frames of Virtual-0's own picture, kept from when $XDG_RUNTIME_DIR/go exists
	rm -f "$XDG_RUNTIME_DIR/go"
	OUTPUT_NAME=Virtual-0 FRAMES=$2 CROP=$3 START_FILE=$XDG_RUNTIME_DIR/go BURST_MS=${BURST_MS:-7000} timeout 60 "$B2/output-frame" "$OUT/$1" > "$OUT/$1.json" 2> "$OUT/$1.err" &
	burst_pid=$!; sleep 1.5
}
burst_wait() { wait "$burst_pid"; log "burst rc=$? $(cut -c1-160 "$OUT/$1.json") $(tail -1 "$OUT/$1.err")"; }

# the rig's own check of output-frame on both outputs, one frame and a short burst each
sc_probe() {
	local o
	for o in 0 1; do
		OUTPUT_NAME=Virtual-$o timeout 20 "$B2/output-frame" "$OUT/probe$o.ppm" 2 > "$OUT/probe$o.json" 2> "$OUT/probe$o.err"; log "probe Virtual-$o one frame rc=$? $(cat "$OUT/probe$o.json") $(tail -2 "$OUT/probe$o.err" | tr '\n' ' ')"
		OUTPUT_NAME=Virtual-$o FRAMES=5 BURST_MS=3000 timeout 20 "$B2/output-frame" "$OUT/probeb$o" > "$OUT/probeb$o.json" 2> "$OUT/probeb$o.err"; log "probe Virtual-$o burst rc=$? $(cut -c1-200 "$OUT/probeb$o.json") $(tail -2 "$OUT/probeb$o.err" | tr '\n' ' ')"
	done
}
alive() { kill -0 "$ps_pid" 2> /dev/null && echo running || echo GONE; }

# Settled 2: the objects plasmashell holds on the compositor after 1, 20 and 200 previews shown and closed
sc_count() {
	local n=${COUNT_N:-200} i
	away; sleep 1; wlc c0000; smaps c0000
	for i in $(seq 1 "$n"); do
		hover 0 "${COUNT_ENTRY:-0}"; sleep 1.4
		if [ "$i" = 1 ]; then cap count-shown-1 0; wlc s0001; fi
		away; sleep 0.9
		case " ${COUNT_AT:-1 20 200} " in *" $i "*) wlc "c$(printf %04d "$i")"; smaps "c$(printf %04d "$i")"; log "plasmashell $(alive) after $i" ;; esac
	done
}

# The count under load: STRESS busy loops inside the container and ticker.py beside it (late sleeps of 80 ms and more into
# ticker.txt), so late frame callbacks happen on purpose; with WLCOUNT_TICK=80 KWin's own stalls are in wlcount.log
sc_stall() {
	local i pids=()
	python3 -I "$TOOLS/../ticker.py" "$OUT/ticker.txt" 80 & pids+=($!)
	for i in $(seq 1 "${STRESS:-4}"); do sh -c 'while :; do :; done' & pids+=($!); done
	log "stall: ${STRESS:-4} busy loops"
	sc_count
	kill "${pids[@]}" 2> /dev/null; wait "${pids[@]}" 2> /dev/null
}

# The same count with a stall made on purpose: the rig's own KWin (this container's) is paused FREEZE seconds in every
# showing, FREEZE_AT seconds after the pointer moved (`sweep`: 0 to 1.15 s in steps of 0.05), so Qt's frame callbacks come late in every build alike (stallmatch.py; trap 26)
sc_freeze() {
	local n=${COUNT_N:-20} i k p at
	for p in /proc/[0-9]*; do [ "$(cat "$p/comm" 2> /dev/null)" = kwin_wayland ] && k=${p#/proc/}; done
	log "freeze: kwin_wayland pid $k, ${FREEZE:-0.3} s in each of $n showings"
	away; sleep 1; wlc c0000
	for i in $(seq 1 "$n"); do
		at=${FREEZE_AT:-0.5}; [ "$at" = sweep ] && at=$(python3 -c "print(round(($i - 1) % 24 * 0.05, 2))")
		hover 0 0; sleep "$at"; kill -STOP "$k"; sleep "${FREEZE:-0.3}"; kill -CONT "$k"; log "paused at $at"; sleep 0.9
		away; sleep 0.9
	done
	wlc "c$(printf %04d "$n")"; log "plasmashell $(alive) after $n"
}

# Settled 3: a refusal lasts as long as its reason (the refusal shim refuses while /tmp/wp1309-refuse exists)
sc_refuse() {
	touch /tmp/wp1309-refuse; log "refusal on"
	hover 0 0; sleep 3; cap refuse-a-refused 0
	rm -f /tmp/wp1309-refuse; log "refusal off; straight to the next entry"
	hover 0 1; sleep 3; cap refuse-b-next 0
	away; sleep 1.5
	hover 0 0; sleep 3; cap refuse-a-again 0
	away; sleep 1
}

# Settled 4: a buffer that cannot be made (memfd_create fails while /tmp/wp1309-memfd exists), then again without
sc_memfd() {
	touch /tmp/wp1309-memfd; log "memfd failure on"
	hover 0 0; sleep 3; cap memfd-failing 0
	away; sleep 1.5; rm -f /tmp/wp1309-memfd; log "memfd failure off"
	hover 0 0; sleep 3; cap memfd-after 0
	away; sleep 1
}

# Settled 4 and step 6: one hover while the read-back fails (WP_READBACK_FAIL) or with no DMA-BUF (WP_NO_DMABUF)
sc_once() {
	hover 0 0; sleep 3; cap once 0; wlc once-shown
	away; sleep 1.5; wlc once-closed
}

# Step 6: no alpha, translucent, rotated, and the control, each a QML window previewing the 3D window wp1309-whole
sc_qml() {
	local uuid mode
	uuid=$(python3 -I -c 'import json, sys
for w in json.load(open(sys.argv[1]))["windows"] or []:
    if w["caption"] == "wp1309-whole": print(w["id"])' "$OUT/windows-start.json")
	log "qml window previews $uuid"
	for mode in ok noalpha translucent rotated; do
		# on Wayland a GL window takes an alpha channel from its EGL config even unasked; a window without one is a
		# software-rendered one (wl_shm XRGB8888), so the opaque case runs on Qt Quick's software backend
		local backend=(); [ "$mode" = noalpha ] && backend=(QT_QUICK_BACKEND=software)
		env WAYLAND_DISPLAY=wl-1309 QT_QPA_PLATFORM=wayland "${backend[@]}" ${QML_KPW:+LD_LIBRARY_PATH=$QML_KPW} QT_LOGGING_RULES=kpipewire_logging.debug=true \
			timeout 30 qml6 "$TOOLS/../preview-window.qml" -- "$mode" "$uuid" > "$OUT/qml-$mode.log" 2>&1 &
		local q=$!
		sleep 5; cap "qml-$mode" 0; wlc "qml-$mode"
		kill "$q" 2> /dev/null; wait "$q" 2> /dev/null; sleep 1
		log "qml $mode: $(grep -h 'wp1309-qml' "$OUT/qml-$mode.log" | tail -1)"
	done
}

# Step 4: the teardown with a frame in flight, TEARDOWN_N times: the entry of a window that changes 60 times a second
sc_teardown() {
	local i
	for i in $(seq 1 "${TEARDOWN_N:-50}"); do
		hover 0 "${TEARDOWN_ENTRY:-0}"; sleep 1.2
		[ "$i" = 1 ] && cap teardown-shown 0
		away; sleep 0.6
	done
	sleep 1; wlc teardown-after; log "plasmashell $(alive) after $i teardowns"
}

# Settled 10: the frames around a layer that goes while the tooltip stays (entry 0 to entry 1), and around its close
sc_switch() {
	hover 0 0; sleep 3; cap switch-a 0
	burst switch-frames 90 "${BURST_CROP:-0,700,3840,332}"
	touch "$XDG_RUNTIME_DIR/go"; hover 0 1
	burst_wait switch-frames
	cap switch-b 0
	burst close-frames 60 "${BURST_CROP:-0,700,3840,332}"
	touch "$XDG_RUNTIME_DIR/go"; away
	burst_wait close-frames
}

# Settled 10: the frames around a resize of the previewed window (wp1309-res: 640x400 to 800x400 and back)
sc_resize() {
	hover 0 "${RESIZE_ENTRY:-0}"; sleep 3; cap resize-before 0
	burst resize-frames 90 "${BURST_CROP:-0,700,3840,332}"
	touch "$XDG_RUNTIME_DIR/go"
	python3 -I "$TOOLS/kwin_script.py" "$OUT/kwin.log" '
workspace.windowList().forEach(function (w) { if (String(w.resourceClass) == "wp1309-res") { var g = w.frameGeometry; w.frameGeometry = {x: g.x, y: g.y, width: 800, height: g.height}; } });' > /dev/null 2>&1
	burst_wait resize-frames
	sleep 1; cap resize-after 0
	away; sleep 1
}

# Step 5: the same entry hovered twice on a window that does not change; the second showing's first frames
sc_twice() {
	hover 0 0; sleep 3; cap twice-1 0
	away; sleep 1.5
	burst twice-frames 60 "${BURST_CROP:-0,700,3840,332}"
	touch "$XDG_RUNTIME_DIR/go"; hover 0 0
	burst_wait twice-frames
	sleep 1; cap twice-2 0
	away; sleep 1
}

# Settled 9: a group of more windows than the tooltip is wide, shown, then the vertical wheel turned over it, which does
# not move its list (every capture shows the same windows); groupscroll moves it
sc_groupwheel() {
	hover 0 0; sleep 3.5; cap groupwheel-shown 0; wlc groupwheel-shown
	local i xy
	# into the tooltip, straight up from the entry, where the wheel turns its list
	xy=$(entry 0 0); step "m:${xy%,*},$((${xy#*,} - 110))"; sleep 1
	for i in 1 2 3; do step "w:15"; sleep 0.8; done
	sleep 1.5; cap groupwheel-after3 0; wlc groupwheel-after3
	for i in 1 2 3 4 5 6; do step "w:15"; sleep 0.8; done
	sleep 1.5; cap groupwheel-after9 0; wlc groupwheel-after9
	away; sleep 1.5; wlc groupwheel-closed
}

# Settled 11: the bytes held for one preview of a 1920x1080 window, while shown and after it closed
sc_big() {
	away; sleep 1; smaps big-before
	hover 0 "${BIG_ENTRY:-0}"; sleep 3.5; cap big-shown 0; smaps big-shown; wlc big-shown
	away; sleep 2.5; smaps big-closed; wlc big-closed
}

# Step 7: real starts, on the final packages, of the programs that load KPipeWire, each with what it showed; a program
# not installed in the image is said and skipped. KPW (libraries mapped), its log and both eyes of Virtual-0 are kept.
kpwmaps() { grep -o '/[^ ]*libKPipeWire[^ ]*' "/proc/$1/maps" 2> /dev/null | sort -u | tr '\n' ' '; }
sc_starts() {
	local senv=(XDG_CONFIG_HOME="$PC" XDG_DATA_HOME="$PD" XDG_CACHE_HOME="$XDG_RUNTIME_DIR/plasma-cache" QT_QPA_PLATFORM=wayland
		XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_SESSION_TYPE=wayland
		QT_LOGGING_RULES=kpipewire_logging.debug=true ${KPW_LIB:+LD_LIBRARY_PATH=$KPW_LIB})
	local p pid
	log "starts: plasmashell pid $ps_pid $(alive), KPipeWire mapped: $(kpwmaps "$ps_pid")"
	# 1. the portal's chooser (xdg-desktop-portal with KDE's backend), asked for one window as a sharing program asks
	local xpk=""; for p in /usr/lib/x86_64-linux-gnu/libexec/xdg-desktop-portal-kde /usr/libexec/xdg-desktop-portal-kde; do [ -x "$p" ] && { xpk=$p; break; }; done
	if [ -n "$xpk" ] && [ -x /usr/libexec/xdg-desktop-portal ]; then
		env "${senv[@]}" "$xpk" > "$OUT/portal-kde.log" 2>&1 & local pk=$!; sleep 2
		env "${senv[@]}" /usr/libexec/xdg-desktop-portal -r > "$OUT/portal.log" 2>&1 & local pf=$!; sleep 2
		env "${senv[@]}" timeout 40 python3 -I "$TOOLS/../portal-ask.py" 14 2 > "$OUT/portal-ask.txt" 2>&1 & local pa=$!
		sleep 7; cap starts-portal-window 0; cap starts-portal-window-s1 1
		log "starts: portal chooser for a window captured; backend pid $pk $(kill -0 $pk 2> /dev/null && echo running || echo GONE), KPipeWire mapped: $(kpwmaps $pk)"
		step "m:900,300"; step "k:1"; sleep 1.5
		wait $pa; log "starts: portal-ask rc=$? $(tr '\n' ' ' < "$OUT/portal-ask.txt" | cut -c1-400)"
		env "${senv[@]}" timeout 40 python3 -I "$TOOLS/../portal-ask.py" 10 1 > "$OUT/portal-ask-output.txt" 2>&1 & pa=$!
		sleep 7; cap starts-portal-output 0; cap starts-portal-output-s1 1
		step "k:1"; sleep 1.5; wait $pa; log "starts: portal-ask for an output rc=$? $(tr '\n' ' ' < "$OUT/portal-ask-output.txt" | cut -c1-300)"
		log "starts: portal backend $(kill -0 $pk 2> /dev/null && echo running || echo GONE) at the end"
		kill $pf $pk 2> /dev/null
	else
		log "starts: not run: xdg-desktop-portal-kde is not installed"
	fi
	# 2. Spectacle recording the 3D output for a few seconds (KPipeWire's recording library)
	if command -v spectacle > /dev/null; then
		spectacle --help > "$OUT/spectacle-help.txt" 2>&1
		mkdir -p "$HOME/Videos"
		env "${senv[@]}" spectacle --record screen > "$OUT/spectacle.log" 2>&1 & pid=$!; sleep 4
		cap starts-spectacle 0; cap starts-spectacle-s1 1
		qdbus6 org.kde.Spectacle / > "$OUT/spectacle-dbus.txt" 2>&1
		qdbus6 > "$OUT/spectacle-names-1.txt" 2>&1; pw-dump > "$OUT/spectacle-pw-1.json" 2> /dev/null
		log "starts: spectacle pid $pid $(kill -0 $pid 2> /dev/null && echo running || echo GONE), KPipeWire mapped: $(kpwmaps $pid); its tray item: $(grep -o "org.kde.StatusNotifierItem-$pid-[0-9]*" "$OUT/spectacle-names-1.txt" | head -1)"
		# a screen chooser, if Spectacle shows one, is answered as a person does: a click on the 3D output
		step "m:960,540"; step "p:272"; step "r:272"; sleep 6
		cap starts-spectacle-rec 0; qdbus6 > "$OUT/spectacle-names-2.txt" 2>&1; pw-dump > "$OUT/spectacle-pw-2.json" 2> /dev/null
		local sni; sni=$(grep -o "org.kde.StatusNotifierItem-$pid-[0-9]*" "$OUT/spectacle-names-2.txt" | head -1)
		log "starts: spectacle after the click: $(kill -0 $pid 2> /dev/null && echo running || echo GONE), tray item ${sni:-none}"
		# stopped as a person stops it: a click on its tray item (the item's Activate)
		if [ -n "$sni" ]; then qdbus6 "$sni" /StatusNotifierItem org.kde.StatusNotifierItem.Activate 0 0 >> "$OUT/spectacle.log" 2>&1; log "starts: spectacle's tray item activated rc=$?"; else kill -INT $pid 2> /dev/null; fi
		sleep 6; kill -0 $pid 2> /dev/null && { cap starts-spectacle-after 0; kill -TERM $pid; sleep 2; }
		wait $pid; log "starts: spectacle ended rc=$?; recordings: $(find "$HOME/Videos" "$HOME" -maxdepth 3 \( -name '*.webm' -o -name '*.mp4' -o -name '*.mkv' -o -name '*.gif' \) -printf '%p %s bytes; ' 2> /dev/null)"
	else
		log "starts: not run: spectacle is not installed"
	fi
	# 3. KRdp's server with an RDP client connected (the server streams the output through KPipeWire's encoded stream)
	if command -v krdpserver > /dev/null; then
		krdpserver --help > "$OUT/krdpserver-help.txt" 2>&1
		openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj /CN=wp1309 -keyout "$XDG_RUNTIME_DIR/krdp.key" -out "$XDG_RUNTIME_DIR/krdp.crt" > "$OUT/krdp-cert.log" 2>&1
		env "${senv[@]}" krdpserver --plasma -u wp1309 -p wp1309pass --port 3389 --certificate "$XDG_RUNTIME_DIR/krdp.crt" --certificate-key "$XDG_RUNTIME_DIR/krdp.key" > "$OUT/krdpserver.log" 2>&1 & pid=$!; sleep 3
		local client=""
		for c in wlfreerdp3 sdl-freerdp3 wlfreerdp; do command -v $c > /dev/null && { client=$c; break; }; done
		if [ -n "$client" ]; then
			env "${senv[@]}" timeout 25 $client /v:127.0.0.1:3389 /u:wp1309 /p:wp1309pass /cert:ignore /size:960x540 > "$OUT/rdp-client.log" 2>&1 & local cl=$!
			sleep 10; cap starts-krdp 0; pw-dump > "$OUT/krdp-pw.json" 2> /dev/null
			log "starts: krdpserver pid $pid $(kill -0 $pid 2> /dev/null && echo running || echo GONE), KPipeWire mapped: $(kpwmaps $pid); client $client $(kill -0 $cl 2> /dev/null && echo running || echo GONE)"
			kill $cl 2> /dev/null; wait $cl
		else
			log "starts: krdpserver started, no RDP client in the image: $(kill -0 $pid 2> /dev/null && echo running || echo GONE), KPipeWire mapped: $(kpwmaps $pid)"
		fi
		sleep 2; kill -TERM $pid 2> /dev/null; sleep 2; wait $pid; log "starts: krdpserver ended rc=$?"
	else
		log "starts: not run: krdp is not installed"
	fi
	# 4. krfb (desktop sharing over VNC)
	if command -v krfb > /dev/null; then
		env "${senv[@]}" krfb --nodialog > "$OUT/krfb.log" 2>&1 & pid=$!; sleep 6
		cap starts-krfb 0
		log "starts: krfb pid $pid $(kill -0 $pid 2> /dev/null && echo running || echo GONE), KPipeWire mapped: $(kpwmaps $pid)"
		kill -TERM $pid 2> /dev/null; sleep 2; wait $pid; log "starts: krfb ended rc=$?"
	else
		log "starts: not run: krfb is not installed"
	fi
	# 5. sparky-stereo-throw: its daemon started by its own command (a Throw needs a Cast device on the network)
	if command -v sparky-stereo-throw > /dev/null; then
		env "${senv[@]}" timeout 30 sparky-stereo-throw list > "$OUT/throw-list.txt" 2>&1; local rc=$?
		pid=$(pgrep -n -f sparky-stereo-throwd)
		log "starts: sparky-stereo-throw list rc=$rc $(head -c 300 "$OUT/throw-list.txt" | tr '\n' ' '); daemon pid ${pid:-none} KPipeWire mapped: $([ -n "$pid" ] && kpwmaps "$pid")"
		[ -n "$pid" ] && kill -TERM "$pid" 2> /dev/null
	else
		log "starts: not run: sparky-stereo-throw is not installed"
	fi
	log "starts: plasmashell $(alive) at the end; crash lines in the logs: $(grep -l -i 'KCrash\|Segmentation fault\|Aborted\|crashed' "$OUT"/*.log 2> /dev/null | tr '\n' ' ')"
}

# Step 7, KRdp alone and repeated (the abort after a client left, fin-starts2): the server on the Plasma protocols, an RDP
# client connected for 10 s, the client leaves, the server is asked to end; KRDP_N times, each status and abort line kept
sc_krdp() {
	local senv=(XDG_CONFIG_HOME="$PC" XDG_DATA_HOME="$PD" XDG_CACHE_HOME="$XDG_RUNTIME_DIR/plasma-cache" QT_QPA_PLATFORM=wayland
		XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_SESSION_TYPE=wayland
		QT_LOGGING_RULES=kpipewire_logging.debug=true)
	local i pid cl rc
	openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj /CN=wp1309 -keyout "$XDG_RUNTIME_DIR/krdp.key" -out "$XDG_RUNTIME_DIR/krdp.crt" > "$OUT/krdp-cert.log" 2>&1
	log "krdp: libkpipewire6 $(dpkg-query -W -f='${Version}' libkpipewire6), krdp $(dpkg-query -W -f='${Version}' krdp)"
	for i in $(seq 1 "${KRDP_N:-3}"); do
		env "${senv[@]}" krdpserver --plasma -u wp1309 -p wp1309pass --port 3389 --certificate "$XDG_RUNTIME_DIR/krdp.crt" --certificate-key "$XDG_RUNTIME_DIR/krdp.key" > "$OUT/krdp-$i.log" 2>&1 & pid=$!; sleep 3
		env "${senv[@]}" timeout 25 wlfreerdp3 /v:127.0.0.1:3389 /u:wp1309 /p:wp1309pass /cert:ignore /size:960x540 > "$OUT/krdp-client-$i.log" 2>&1 & cl=$!
		sleep 10; log "krdp $i: server $(kill -0 $pid 2> /dev/null && echo running || echo GONE), client $(kill -0 $cl 2> /dev/null && echo running || echo GONE), frames encoded: $(grep -o 'frame [IP]:[0-9]*' "$OUT/krdp-$i.log" | tr '\n' ' ')"
		kill $cl 2> /dev/null; wait $cl; sleep 3
		log "krdp $i: 3 s after the client left: server $(kill -0 $pid 2> /dev/null && echo running || echo GONE)"
		kill -TERM $pid 2> /dev/null; sleep 3; kill -0 $pid 2> /dev/null && { kill -KILL $pid; log "krdp $i: KILLED, it did not end on TERM"; }
		wait $pid; rc=$?
		log "krdp $i: ended rc=$rc; encoder summary lines: $(grep -c 'libx264 @.*kb/s' "$OUT/krdp-$i.log"); abort lines: $(grep -h 'free()\|KCrash\|double free\|corrupted' "$OUT/krdp-$i.log" | tr '\n' ' ')"
		sleep 2
	done
}

# Settled 9, the list turned: the group's tooltip shown, then its list moved by each input a person has (a tilted wheel
# or a touchpad, a mouse drag, a touch swipe), each followed by a capture and the layers' places from the log
layers_now() { grep -o 'the layer at QRect([^)]*)' "$OUT/plasmashell.log" | tail -${1:-8} | sed 's/the layer at //' | tr '\n' ' '; }
sc_groupscroll() {
	hover 0 0; sleep 3.5; cap groupscroll-shown 0; wlc groupscroll-shown
	local xy x y i
	xy=$(entry 0 0); x=${xy%,*}; y=$((${xy#*,} - 110))
	step "m:$x,$y"; sleep 1
	for i in 1 2 3 4 5 6; do step "hw:15"; sleep 0.5; done
	sleep 1.5; cap groupscroll-hwheel 0; wlc groupscroll-hwheel; log "groupscroll after the horizontal wheel: $(layers_now)"
	step "m:1400,$y"; sleep 0.5; step "p:272"; for i in $(seq 1 20); do step "m:$((1400 - i * 40)),$y"; done; step "r:272"; sleep 2
	cap groupscroll-drag 0; wlc groupscroll-drag; log "groupscroll after the mouse drag: $(layers_now)"
	step "sw:1400,$y,200,$y,600"; sleep 2.5
	cap groupscroll-swipe 0; wlc groupscroll-swipe; log "groupscroll after the touch swipe: $(layers_now)"
	away; sleep 1.5; wlc groupscroll-closed
}

# ---- continuation 3 ----

flatlog() { log "$1: $(grep -h "shows its pair\|shown as its left view\|connection failed\|connection is made" "$OUT/plasmashell.log" | tail -n "${2:-1}" | sed 's/^kpipewire_logging: PipeWireSourceItem: //; s/PipeWireThumbnail_QMLTYPE_[0-9]*([^)]*)//' | cut -c1-260 | tr '\n' '|')"; }

# Settled 5: the layers' connection fails while a preview shows (c3-shim.so, C3_DEAD_FILE=/tmp/wp1309-dead), the entry
# hovered again while it keeps failing, then again once the reads work
sc_dead() {
	hover 0 0; sleep 3; cap dead-a-before 0; flatlog "dead: before"
	touch /tmp/wp1309-dead; log "the layers' reads fail"; sleep 2; cap dead-b-failed 0; flatlog "dead: failed while shown" 2
	log "plasmashell $(alive)"
	away; sleep 1.5; hover 0 0; sleep 3; cap dead-c-again 0; flatlog "dead: shown again, still failing" 2
	away; sleep 1.5; rm -f /tmp/wp1309-dead; log "the layers' reads work"
	hover 0 1; sleep 3; cap dead-d-next 0; flatlog "dead: the next entry" 2
	away; sleep 1.5; hover 0 0; sleep 3; cap dead-e-after 0; flatlog "dead: the first entry again" 2
	log "plasmashell $(alive), it answers: $(timeout 10 qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(panels().length)' 2> /dev/null | tail -1) panels"
	away; sleep 1
}

mode3d() { # 1 or 0: Virtual-0's own mode with or without 3D, as Display Settings switches it
	local id; id=$(kscreen-doctor -j 2> /dev/null | python3 -I -c 'import json, sys
d = json.load(sys.stdin); o = [o for o in d["outputs"] if o["name"] == "Virtual-0"][0]
c = [m for m in o["modes"] if m.get("stereo3D") == int(sys.argv[1]) and m["size"]["width"] == int(sys.argv[2])]
print(c[0]["id"] if c else "")' "$1" "$W")
	kscreen-doctor "output.Virtual-0.mode.$id" >> "$OUT/kscreen-doctor.log" 2>&1; log "Virtual-0 mode $id (3D $1) rc=$?"
}

# Settled 7: 3D switched off on the output while a preview shows, and on again
sc_off3d() {
	hover 0 "${ENTRY:-0}"; sleep 3; cap off3d-a-on 0; flatlog "off3d: on"
	mode3d 0; sleep 3; cap off3d-b-off 0; flatlog "off3d: off, the preview as it was"
	mode3d 1; sleep 3; cap off3d-b2-back 0; flatlog "off3d: on again, the preview never left"
	mode3d 0; sleep 3
	away; sleep 1.5; hover 0 "${ENTRY:-0}"; sleep 3; cap off3d-c-off-again 0; flatlog "off3d: off, hovered again"
	mode3d 1; sleep 3; cap off3d-d-on 0; flatlog "off3d: on again, the preview as it was"
	away; sleep 1.5; hover 0 "${ENTRY:-0}"; sleep 3; cap off3d-e-on-again 0; flatlog "off3d: on, hovered again"
	log "plasmashell $(alive)"; away; sleep 1
}

wscript() { python3 -I "$TOOLS/kwin_script.py" "$OUT/kwin.log" "workspace.windowList().forEach(function (w) { if (String(w.resourceClass) == '$1') { $2 } });" > /dev/null 2>&1; }

# Settled 7: the previewed window (wp1309-whole) minimized while its preview shows, hovered again, and brought back
sc_minimize() {
	local e=${ENTRY:-0}
	hover 0 "$e"; sleep 3; cap minimize-a-before 0; flatlog "minimize: before"
	wscript wp1309-whole "w.minimized = true;"; sleep 2.5; cap minimize-b-minimized 0; flatlog "minimize: minimized while shown"
	away; sleep 1.5; hover 0 "$e"; sleep 3; cap minimize-c-hovered 0; flatlog "minimize: hovered minimized"
	wscript wp1309-whole "w.minimized = false;"; sleep 2.5; cap minimize-d-back 0; flatlog "minimize: brought back while shown"
	away; sleep 1.5; hover 0 "$e"; sleep 3; cap minimize-e-hovered 0; flatlog "minimize: hovered again"
	log "plasmashell $(alive)"; away; sleep 1
}

# Settled 7: wp1309-whole on the 2D output, then across both outputs (its middle on the 3D one, then on the 2D one),
# previewed from the panel of the 3D output and from that of the 2D one
sc_across() {
	local e=${ENTRY:-0} p x
	for p in on2d:$((W + 100)) mostly3d:$((W - 440)) mostly2d:$((W - 200)); do
		x=${p#*:}; p=${p%:*}
		wscript wp1309-whole "w.frameGeometry = {x: $x, y: 40, width: w.frameGeometry.width, height: w.frameGeometry.height};"; sleep 1.5
		hover 0 "$e"; sleep 3; cap "across-$p-from3d" 0; flatlog "across: $p from the 3D output's panel"
		away; sleep 1.5
		hover 1 "$e"; sleep 3; cap "across-$p-from2d" 1; flatlog "across: $p from the 2D output's panel"
		away; sleep 1.5
	done
	log "plasmashell $(alive)"
}

# Settled 7: the 3D output removed while a preview shows on it, and given back
sc_removed() {
	hover 0 "${ENTRY:-0}"; sleep 3; cap removed-a-before 0; flatlog "removed: before"
	kscreen-doctor output.Virtual-0.disable >> "$OUT/kscreen-doctor.log" 2>&1; log "Virtual-0 disabled rc=$?"; sleep 4
	kscreen-doctor -o 2> /dev/null | sed "s/\x1b\[[0-9;]*m//g" > "$OUT/outputs-removed.txt"
	flatlog "removed: gone"; log "plasmashell $(alive)"; cap removed-b-other 1
	kscreen-doctor output.Virtual-0.enable >> "$OUT/kscreen-doctor.log" 2>&1; log "Virtual-0 enabled rc=$?"; sleep 5
	kscreen-doctor -o 2> /dev/null | sed "s/\x1b\[[0-9;]*m//g" > "$OUT/outputs-back.txt"
	hover 0 "${ENTRY:-0}"; sleep 3; cap removed-c-back 0; flatlog "removed: given back, hovered"
	log "plasmashell $(alive)"; away; sleep 1
}

# Settled 6: the processor time of plasmashell and of the compositor, the buffers each of their surfaces was given
# (wlcount.so, WLCOUNT_ATTACH=1) and the bytes held, over COST_S seconds without and with the preview of entry 0, whose
# window changes 60 times a second
ticks() { awk '{ sub(/^.*\) /, ""); print $12 + $13 }' "/proc/$1/stat"; }
sc_cost() {
	local s=${COST_S:-20} k label p0 p1 k0 k1 t0 t1
	k=$kw
	away; sleep 2
	for label in idle shown idle2 shown2; do
		case $label in shown*) hover 0 0; sleep 4 ;; *) away; sleep 3 ;; esac
		wlc "cost-$label-a"; p0=$(ticks "$ps_pid"); k0=$(ticks "$k"); t0=$(date +%s%N)
		sleep "$s"
		p1=$(ticks "$ps_pid"); k1=$(ticks "$k"); t1=$(date +%s%N); wlc "cost-$label-b"
		echo "$label $(( (t1 - t0) / 1000000 )) ms plasmashell_ticks $((p1 - p0)) kwin_ticks $((k1 - k0)) hz $(getconf CLK_TCK) load $(cut -d' ' -f1-3 /proc/loadavg)" >> "$OUT/cost.txt"
		smaps "cost-$label"
		[ "$label" = shown ] && cap cost-shown 0
	done
	log "cost: $(tr '\n' '|' < "$OUT/cost.txt")"; log "plasmashell $(alive)"; away; sleep 1
}

# ---- continuation 4 ----
# Point 2: the compositor holds every buffer of a see-through pair's layer (c3-shim.so, C3_HOLD_FILE=/tmp/wp1309-hold) while
# the window goes on changing: three captures of both eyes during it
sc_hold() {
	hover 0 0; sleep 3; cap hold-a-before 0; flatlog "hold: before"
	touch /tmp/wp1309-hold; log "no buffer is given back"; sleep 1.5
	cap hold-b-held 0; sleep 0.7; cap hold-c-held 0; sleep 0.7; cap hold-d-held 0; flatlog "hold: held"
	rm -f /tmp/wp1309-hold; away; sleep 1.5; hover 0 0; sleep 3; cap hold-e-after 0; flatlog "hold: a later preview"
	log "held back $(grep -c "release is held back" "$OUT/plasmashell.log"), told: $(grep -h "held every buffer" "$OUT/plasmashell.log" | cut -c1-200 | tr '\n' '|')"
	log "plasmashell $(alive)"; away; sleep 1
}

# Point 4: 3D off, the preview opened, 3D on: the preview is a pair in its layer without another hover
sc_on3d() {
	local n t0 i
	mode3d 0; sleep 3; hover 0 "${ENTRY:-0}"; sleep 3; cap on3d-a-off 0; flatlog "on3d: off"
	n=$(grep -c "shows its pair in its layer" "$OUT/plasmashell.log"); t0=$(date +%s%N); mode3d 1
	log "on3d: the mode asked for took $(( ($(date +%s%N) - t0) / 1000000 )) ms"
	for i in $(seq 100); do [ "$(grep -c "shows its pair in its layer" "$OUT/plasmashell.log")" -gt "$n" ] && break; sleep 0.05; done
	log "on3d: in its layer $([ "$i" -lt 100 ] && echo "after $(( ($(date +%s%N) - t0) / 1000000 )) ms from the switch's start" || echo "never in 5 s")"
	sleep 5; cap on3d-b-on 0; flatlog "on3d: on, the preview as it was"
	log "on3d reason: $(grep -h "one view" "$OUT/plasmashell.log" | tail -1 | cut -c1-260)"
	away; sleep 1.5; hover 0 "${ENTRY:-0}"; sleep 3; cap on3d-c-again 0; flatlog "on3d: hovered again"
	# the same twice more in one session
	mode3d 0; sleep 3; away; sleep 1.5; hover 0 "${ENTRY:-0}"; sleep 3; mode3d 1; sleep 5; cap on3d-d-second 0; flatlog "on3d: a second time"
	log "plasmashell $(alive)"; away; sleep 1
}

# Point 5: the layers' connection fails FAIL_N times in one session while previews open and close; the event files each
# connection holds counted in /proc
fds() { ls -l "/proc/$ps_pid/fd" 2> /dev/null | grep -c 'anon_inode:\[eventfd\]'; }
sc_fail20() {
	local n=${FAIL_N:-20} i
	hover 0 0; sleep 2.5; away; sleep 1.5; log "fail20: event files before $(fds)"; wlc f00
	for i in $(seq 1 $((n * 4))); do
		[ "$(grep -c "the layers. read fails" "$OUT/plasmashell.log")" -ge "$n" ] && break # a failure needs an event to read
		hover 0 $((i % 2)); sleep "$(python3 -c "print(0.3 + ($i % 7) * 0.25)")"
		touch /tmp/wp1309-dead; sleep "$(python3 -c "print(0.05 + ($i % 3) * 0.2)")"
		[ $((i % 2)) = 0 ] && { hover 0 $(((i + 1) % 2)); sleep 0.2; }
		rm -f /tmp/wp1309-dead; away; sleep "$(python3 -c "print(0.2 + ($i % 4) * 0.3)")"
		[ "$(alive)" = running ] || { log "fail20: plasmashell GONE at failure $i"; break; }
	done
	sleep 1; hover 0 0; sleep 3; cap fail20-after 0; flatlog "fail20: after"; away; sleep 1.5
	log "fail20: event files after $(fds)"; wlc f20
	log "fail20: failures $(grep -c "the layers. read fails" "$OUT/plasmashell.log") in $i rounds, made $(grep -c "connection is made" "$OUT/plasmashell.log") freed $(grep -c "connection is freed" "$OUT/plasmashell.log") last: $(grep -h "connection is freed" "$OUT/plasmashell.log" | tail -1 | grep -o 'left:.*')"
	log "plasmashell $(alive), it answers: $(timeout 10 qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(panels().length)' 2> /dev/null | tail -1) panels"
}
