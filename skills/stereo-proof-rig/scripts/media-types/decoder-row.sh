#!/bin/bash
# SPDX-License-Identifier: MIT
# decoder-row.sh FILE OUT: one fresh KDE session in the rig (the person, uid 1000) that opens FILE the way a double
# click in Dolphin does (KIO's OpenUrlJob through kioclient exec, with the session's /etc/xdg/plasma-workspace/env
# sourced as a login does), then says which decoder the player used and what it cost:
#   environ.txt   the GPU and decoding variables in the player's own environment (/proc/PID/environ), which is what
#                 KIO's launch (sparky-stereo-gpu-env --app) gave it
#   load.json     the player's processor time (utime+stime of every thread) and the whole container's (cgroup
#                 cpu.stat) between START_AT and START_AT+MEASURE seconds, as percent of one core
#   vlc-decoder.txt  VLC's own lines about its decoder; late.txt the count of pictures VLC dropped as too late
#   cap.png, windows.json, sound.json  the screen at START_AT+2 s, KWin's windows, the null sink's level
# Every file is written to a memory filesystem while the row runs (/run/row, a --tmpfs of the container: a disk write
# can stall for up to a second at the journal's commit) and copied to OUT at the end.
# Env: START_AT (default 4), MEASURE (default 20), COPY_BACK (true|false: the person's [Decoding] CopyBack in
#      ~/.config/sparky-stereo-graphicsrc, as the Graphics page writes it; unset: nothing written), VLC_HW (the
#      [avcodec] avcodec-hw value in VLC Stereo's vlcrc; unset: VLC's own default, any), PLAYERS_GPU (the Graphics
#      page's [Render] Players, an id of sparky-stereo-gpu-env --list), DESKTOP_CARD (amd: KWin on the AMD card when the
#      container has both, kwin-card.txt says which), ROW_LANG (the session's LANG, default C.UTF-8), TOOLS, HERE,
#      PRELOAD (a library preloaded into the player only, such as egltrace.so: LD_PRELOAD on kioclient, whose
#      environment KIO hands the program it starts), CENSUS (1: kioclient and everything it starts run under strace,
#      and crashes.txt lists each process that died by a crash signal, so a crash with the core limit of 1, which no
#      core file and no coredumpctl record shows, is still said; needs strace in the image), OTHER_GPU (true|false:
#      the person's [Decoding] OtherGpu, the page's "Decode on another GPU"), SECOND_FILE (a second film opened the
#      same way after the measured span, which the running player takes, as a second double click does; cap2.png
#      SECOND_WAIT seconds later, default 6: what a person sees of a film played second in one session),
#      DEFAULT_APP (TYPE=DESKTOP_ID, such as video/mp4=org.kde.dragonplayer.desktop: the person's default for the film's
#      type in ~/.config/mimeapps.list, so the double click starts that player through KIO's launch, as for a person
#      who chose it), PLAYER_COMM (the player's process name, an extended regular expression; default vlc|vlc-stereo;
#      ps shows at most 15 characters of it), TRACE_PATHS (device files, space separated, such as "/dev/nvidiactl
#      /dev/nvidia0": every call of kioclient and what it starts on them, with its call stack, goes to opened-by.txt,
#      which says what code opened a card; strace -k in the image; not with CENSUS, and not a load row),
#      PLAYER_LOG_RULES (Qt logging rules added for the session's programs, such as
#      "qt.multimedia.ffmpeg*.debug=true": the player's lines go to logs/open.log with its standard error).
# gpu-fds.txt and gpu-libs.txt say on which card the player draws and decodes (see below); gpu-fds-time.tsv says
# when the player first held each GPU device file (seconds after the double click, descriptor, device), so a card
# opened only for a moment (a device list, a capability probe) shows even when it is closed again before the end.
set -u
FILE=${1:?file}; OUT=${2:?out}
HERE=${HERE:-$(cd "$(dirname "$0")" && pwd)}; TOOLS=${TOOLS:-$HERE/..}
R=/run/row; mkdir -p "$R/logs" "$OUT"
export HOME=$R/home XDG_RUNTIME_DIR=/tmp/rt-$$ LANG=${ROW_LANG:-C.UTF-8}
mkdir -p "$HOME/.config/vlc-stereo" "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
export XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_SESSION_TYPE=wayland XDG_MENU_PREFIX=plasma-
export KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1
export QT_LOGGING_RULES="kwin_scripting.debug=true;js.debug=true;kwin_core.debug=true${PLAYER_LOG_RULES:+;$PLAYER_LOG_RULES}"
export PIPEWIRE_RUNTIME_DIR=$XDG_RUNTIME_DIR PULSE_RUNTIME_PATH=$XDG_RUNTIME_DIR/pulse
set +u; for f in /etc/xdg/plasma-workspace/env/*.sh; do [ -r "$f" ] && . "$f"; done; set -u
printf '[core]\nfile-logging=1\nlogfile=%s/logs/vlc.log\nlog-verbose=2\n[qt]\nqt-privacy-ask=0\n' "$R" > "$HOME/.config/vlc-stereo/vlcrc"
[ -n "${VLC_HW:-}" ] && printf '[avcodec]\navcodec-hw=%s\n' "$VLC_HW" >> "$HOME/.config/vlc-stereo/vlcrc"
if [ -n "${COPY_BACK:-}${OTHER_GPU:-}" ]; then
	printf '[Decoding]\n' >> "$HOME/.config/sparky-stereo-graphicsrc"
	[ -n "${COPY_BACK:-}" ] && printf 'CopyBack=%s\n' "$COPY_BACK" >> "$HOME/.config/sparky-stereo-graphicsrc"
	[ -n "${OTHER_GPU:-}" ] && printf 'OtherGpu=%s\n' "$OTHER_GPU" >> "$HOME/.config/sparky-stereo-graphicsrc"
fi
# the rig sees the host's /sys (every card) but only the card it was given in /dev: Automatic would name a card the
# player cannot open, so a row names the container's card as the person's choice for players, as on a one-card machine
[ -n "${PLAYERS_GPU:-}" ] && printf '[Render]\nPlayers=%s\n' "$PLAYERS_GPU" >> "$HOME/.config/sparky-stereo-graphicsrc"
[ -n "${DEFAULT_APP:-}" ] && printf '[Default Applications]\n%s\n' "$DEFAULT_APP" > "$HOME/.config/mimeapps.list"
main() {
	pipewire > "$R/logs/pipewire.log" 2>&1 &
	sleep 1.5; wireplumber > "$R/logs/wireplumber.log" 2>&1 & pipewire-pulse > "$R/logs/pulse.log" 2>&1 & sleep 1.5
	pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=rig-null media.class=Audio/Sink object.linger=true audio.position=[FL FR] }' > "$R/logs/sink.log" 2>&1
	sleep 1; pactl set-default-sink rig-null 2>> "$R/logs/sink.log"
	# DESKTOP_CARD=amd: KWin's virtual backend takes the first node of /dev/dri that starts EGL (the NVIDIA one in a
	# container given both); with Mesa's EGL vendor alone the NVIDIA node fails and KWin draws on the AMD card
	kwin_env=(); [ "${DESKTOP_CARD:-}" = amd ] && kwin_env=(env __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json)
	"${kwin_env[@]}" kwin_wayland --virtual --xwayland --socket=w --width 1920 --height 1080 > "$R/logs/kwin.log" 2>&1 &
	for i in $(seq 1 160); do test -S "$XDG_RUNTIME_DIR/w" && break; sleep .25; done
	sleep 2; export WAYLAND_DISPLAY=w DISPLAY=:0
	# D-Bus started before KWin: services it activates (the desktop portal's KDE and KWallet backends) get the display
	# from its activation environment, or abort at start (signal 6, about 14 times a row, each a kernel coredump line)
	dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY XDG_RUNTIME_DIR XDG_CURRENT_DESKTOP > "$R/logs/dbus-env.log" 2>&1
	grep -m1 'Added render device' "$R/logs/kwin.log" > "$R/kwin-card.txt"
	kbuildsycoca6 > "$R/logs/sycoca.log" 2>&1
	parecord -d rig-null.monitor --file-format=wav --format=s16le --rate=48000 --channels=2 "$R/rec.wav" 2>/dev/null & rp=$!
	t0=$(date +%s.%N)
	launch=(kioclient exec "$FILE")
	[ -n "${PRELOAD:-}" ] && launch=(env LD_PRELOAD="$PRELOAD" "${launch[@]}")
	[ "${CENSUS:-}" = 1 ] && launch=(strace -f -qq -e trace=none -e signal=SIGSEGV,SIGABRT,SIGBUS,SIGILL,SIGFPE,SIGTRAP,SIGSYS -o "$R/census.txt" "${launch[@]}")
	if [ -n "${TRACE_PATHS:-}" ]; then
		paths=(); for p in $TRACE_PATHS; do paths+=(-P "$p"); done
		launch=(strace -f -qq -k -e signal=none "${paths[@]}" -o "$R/opened-by.txt" "${launch[@]}")
	fi
	"${launch[@]}" > "$R/logs/open.log" 2>&1 &
	pid=""
	for i in $(seq 1 40); do pid=$(ps -e -o pid=,comm= | awk -v re="^(${PLAYER_COMM:-vlc|vlc-stereo})$" '$2 ~ re {print $1; exit}'); [ -n "$pid" ] && break; sleep .25; done
	ps -e -o pid=,comm=,args= > "$R/ps.txt"
	# every (descriptor, device) pair the player holds, written once when first seen, every 0.2 s until the end of the
	# measured span; a device opened and closed between two looks is missed (strace -e trace=openat answers that)
	watch_fds() {
		local seen=" " fd t k
		while [ -d "/proc/$pid" ]; do
			for fd in /proc/$pid/fd/*; do
				t=$(readlink "$fd" 2>/dev/null) || continue
				case $t in /dev/dri/*|/dev/nvidia*) ;; *) continue ;; esac
				k="${fd##*/}=$t"
				case $seen in *" $k "*) continue ;; esac
				seen="$seen$k "
				printf '%s\t%s\t%s\n' "$(awk -v a="$t0" -v b="$(date +%s.%N)" 'BEGIN { printf "%.2f", b - a }')" "${fd##*/}" "$t"
			done
			sleep 0.2
		done
	}
	wp=""; [ -n "$pid" ] && { watch_fds > "$R/gpu-fds-time.tsv" & wp=$!; }
	[ -n "$pid" ] && tr '\0' '\n' < "/proc/$pid/environ" | grep -E '^(DRI_PRIME|__NV|__GLX|__EGL|MESA|LIBVA|NVD_|VDPAU|MEDIA_GPU|VK_|CUDA|LIBGL|SPARKY)' | sort > "$R/environ.txt"
	sample() { # the player's ticks, the container's microseconds
		local p=0; [ -n "$pid" ] && [ -r "/proc/$pid/stat" ] && p=$(awk '{print $14 + $15}' "/proc/$pid/stat")
		echo "$p $(awk '$1 == "usage_usec" {print $2}' /sys/fs/cgroup/cpu.stat)"
	}
	python3 -c "import time; time.sleep(max(0, ${START_AT:-4} - (time.time() - $t0)))"; a=$(sample); ta=$(date +%s.%N)
	sleep 2; python3 "$TOOLS/capture.py" "$R/cap.png" > "$R/cap.json" 2>> "$R/logs/capture.log"
	python3 "$TOOLS/kwin_windows.py" "$R/logs/kwin.log" > "$R/windows.json" 2>> "$R/logs/capture.log"
	python3 -c "import time; time.sleep(max(0, ${MEASURE:-20} - (time.time() - $ta)))"; b=$(sample); tb=$(date +%s.%N)
	[ -n "$wp" ] && kill "$wp" 2>/dev/null
	# on which card the player works: each GPU file it holds with the kernel's fdinfo (drm-pdev names the card,
	# drm-engine-* the nanoseconds each engine ran for this file: dec/vcn is the video decoder), and the decoder
	# drivers it mapped (radeonsi or nvidia VA-API, libvdpau_nvidia, NVIDIA's libnvcuvid for NVDEC)
	if [ -n "$pid" ]; then
		for fd in /proc/$pid/fd/*; do
			t=$(readlink "$fd" 2>/dev/null) || continue
			case $t in /dev/dri/*|/dev/nvidia*) ;; *) continue ;; esac
			printf '%s\t%s\t%s\n' "${fd##*/}" "$t" "$(grep -E '^drm-(driver|pdev|engine-[a-z]+):' "/proc/$pid/fdinfo/${fd##*/}" 2>/dev/null | tr -s ' \t' ' ' | tr '\n' ';')"
		done > "$R/gpu-fds.txt"
		grep -o -E '/[^ ]*(drv_video|vdpau|nvcuvid|libcuda\.so|libEGL_[a-z]+|libGLX_[a-z]+|dri/[a-z0-9_]+)[^ ]*' "/proc/$pid/maps" | sort -u > "$R/gpu-libs.txt"
	fi
	python3 - "$a" "$b" "$ta" "$tb" "$(getconf CLK_TCK)" "$(nproc)" "${pid:-}" > "$R/load.json" <<'PY'
import json, sys
a, b = [list(map(float, x.split())) for x in sys.argv[1:3]]
secs = float(sys.argv[4]) - float(sys.argv[3]); tck = float(sys.argv[5])
print(json.dumps({"seconds": round(secs, 2), "player_pid": sys.argv[7] or None,
                  "player_core_percent": round((b[0] - a[0]) / tck / secs * 100, 1),
                  "container_core_percent": round((b[1] - a[1]) / 1e6 / secs * 100, 1), "cpus": int(sys.argv[6])}))
PY
	if [ -n "${SECOND_FILE:-}" ]; then
		kioclient exec "$SECOND_FILE" > "$R/logs/open2.log" 2>&1 &
		sleep "${SECOND_WAIT:-6}"; python3 "$TOOLS/capture.py" "$R/cap2.png" > "$R/cap2.json" 2>> "$R/logs/capture.log"
		ps -e -o pid=,comm= | awk -v re="^(${PLAYER_COMM:-vlc|vlc-stereo})$" '$2 ~ re {print $1}' > "$R/players2.txt"
	fi
	kill -INT $rp 2>/dev/null; wait $rp 2>/dev/null
	[ -n "$pid" ] && kill -TERM "$pid" 2>/dev/null; sleep 1.5; [ -n "$pid" ] && kill -KILL "$pid" 2>/dev/null
	kill $(jobs -p) 2>/dev/null; sleep 1
}
export -f main
export FILE R HERE TOOLS START_AT MEASURE DESKTOP_CARD PRELOAD CENSUS SECOND_FILE SECOND_WAIT PLAYER_COMM TRACE_PATHS
dbus-run-session -- bash -c main
grep -i -E 'avcodec warning|avcodec error|hw decoder|hardware-only|copy-back|software decoding|Default decoder GPU|media-gpu-route|decoding-said|another GPU|chosen for players|No GPU of this computer|trying format|using .*(decoder|converter|vout|video output)|vaapi|vdpau|nvdec|cuda|dav1d|precision|cannot be reused|failed to|GL_RENDERER|renderer|render node' "$R/logs/vlc.log" 2>/dev/null | head -120 > "$R/vlc-decoder.txt"
grep -c -i 'too late' "$R/logs/vlc.log" > "$R/late.txt" 2>/dev/null
# the processes the census saw die by a crash signal ("+++ killed by SIGABRT (core dumped) +++"), with their names;
# the player's own end at the row's close is SIGTERM or SIGKILL and is not listed
if [ -f "$R/census.txt" ]; then
	grep -E '\+\+\+ killed by SIG(SEGV|ABRT|BUS|ILL|FPE|TRAP|SYS)' "$R/census.txt" > "$R/crashes.txt"
	printf 'census: %s processes died by a crash signal\n' "$(wc -l < "$R/crashes.txt")" >> "$R/crashes.txt"
fi
python3 "$HERE/patterns.py" level "$R/rec.wav" > "$R/sound.json" 2>/dev/null || echo '{"rms_dbfs": null}' > "$R/sound.json"
rm -rf "$R/home/.cache"; cp -a "$R/." "$OUT/"; rm -rf "$XDG_RUNTIME_DIR"
