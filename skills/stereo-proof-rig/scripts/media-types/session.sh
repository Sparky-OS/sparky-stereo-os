#!/bin/bash
# SPDX-License-Identifier: MIT
# session.sh LIST OUT: one KDE session in the rig (the person, uid 1000) that opens each file of LIST the way a double
# click in Dolphin does (KIO's OpenUrlJob, through kioclient exec), then for each file: which program started (the new
# processes and KWin's windows), a capture of the screen and whether the reference picture is on it (patterns.py find),
# the sound that reached a null sink (recorded from its monitor, patterns.py level), the program's own log lines about
# its decoder, and closes what started. One JSON line per file in OUT/rows.jsonl.
# Env: WAIT (seconds before the capture, default 8), REC (seconds of sound, default 5), TOOLS (stereo-proof-rig scripts),
#      HERE (this folder), KSD (kscreen-doctor arguments for the output, e.g. a 3D twin mode), SHIFT (stereo rows),
#      SESSION_ENV (1 = source /etc/xdg/plasma-workspace/env/*.sh, the session's own environment, as a login does),
#      OPEN_WITH (a program to open each file with, as Open With does, instead of the default: elisa, vlc-stereo),
#      PRIVACY_ASKED, VLCRC, VLCRC_SEED (VLC Stereo's settings file in the fresh home, below).
set -u
LIST=${1:?list}; OUT=${2:?out}
# every file of a timed row goes to the container's memory filesystem while it runs (run.sh mounts /run/row; a disk write
# can stall for up to a second at the journal's commit) and is copied to OUT at the end
FINAL=$OUT; [ -d /run/row ] && [ -w /run/row ] && OUT=/run/row/session
HERE=${HERE:-$(cd "$(dirname "$0")" && pwd)}; TOOLS=${TOOLS:-$HERE/..}
mkdir -p "$OUT/caps" "$OUT/rec" "$OUT/logs"
export HOME=$OUT/home XDG_RUNTIME_DIR=/tmp/rt-$$ LANG=C.UTF-8
rm -rf "$HOME"; mkdir -p "$HOME/.config" "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
export XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_SESSION_TYPE=wayland XDG_MENU_PREFIX=plasma-
export KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_VIRTUAL_STEREO_MODES=1
export QT_LOGGING_RULES="kwin_scripting.debug=true;js.debug=true"
export PIPEWIRE_RUNTIME_DIR=$XDG_RUNTIME_DIR PULSE_RUNTIME_PATH=$XDG_RUNTIME_DIR/pulse
if [ "${SESSION_ENV:-1}" = 1 ]; then set +u; for f in /etc/xdg/plasma-workspace/env/*.sh; do [ -r "$f" ] && . "$f"; done; set -u; fi
env | grep -E '^(XDG_|KDE|__GLX|__EGL|MESA|LIBGL|LIBVA|VDPAU|QT_)' | sort > "$OUT/env.txt"
# VLC Stereo writes its own log for every start (its decoder lines), in the person's configuration
# (VLC Stereo reads ~/.config/vlc-stereo/vlcrc); PRIVACY_ASKED=0 leaves the first-start privacy question as a new account has it
mkdir -p "$HOME/.config/vlc-stereo"
printf '[core]\nfile-logging=1\nlogfile=%s/logs/vlc.log\nlog-verbose=2\n' "$OUT" > "$HOME/.config/vlc-stereo/vlcrc"
[ "${PRIVACY_ASKED:-1}" = 1 ] && printf '[qt]\nqt-privacy-ask=0\n' >> "$HOME/.config/vlc-stereo/vlcrc"
# VLCRC=none: no vlcrc at all, as a new account has (VLC then writes no log); VLCRC_SEED=FILE: the person's own vlcrc
# instead, its sum kept before (vlcrc-before.sha256) and after the row (vlcrc-after.sha256), to show it was not written
[ "${VLCRC:-}" = none ] && rm -f "$HOME/.config/vlc-stereo/vlcrc"
[ -n "${VLCRC_SEED:-}" ] && cp "$VLCRC_SEED" "$HOME/.config/vlc-stereo/vlcrc"
[ -e "$HOME/.config/vlc-stereo/vlcrc" ] && (cd "$HOME" && sha256sum .config/vlc-stereo/vlcrc) > "$OUT/vlcrc-before.sha256"
main() {
	pipewire > "$OUT/logs/pipewire.log" 2>&1 & pw=$!
	sleep 1.5; wireplumber > "$OUT/logs/wireplumber.log" 2>&1 & wp=$!; pipewire-pulse > "$OUT/logs/pulse.log" 2>&1 & pp=$!; sleep 1.5
	pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=rig-null media.class=Audio/Sink object.linger=true audio.position=[FL FR] }' > "$OUT/logs/sink.log" 2>&1
	sleep 1; pactl set-default-sink rig-null 2>> "$OUT/logs/sink.log"; wpctl status > "$OUT/wpctl.txt" 2>&1
	kwin_wayland --virtual --xwayland --socket=w --width 1920 --height 1080 > "$OUT/logs/kwin.log" 2>&1 & kp=$!
	for i in $(seq 1 160); do test -S "$XDG_RUNTIME_DIR/w" && break; sleep .25; done
	sleep 2
	export WAYLAND_DISPLAY=w DISPLAY=:0
	# D-Bus started before KWin: the portal's KDE and KWallet backends need the display in its activation environment,
	# or each aborts at start (signal 6); with it a type no program takes opens the portal's chooser, as a person sees
	dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY XDG_RUNTIME_DIR XDG_CURRENT_DESKTOP > "$OUT/logs/dbus-env.log" 2>&1
	if [ -n "${KSD:-}" ]; then for a in $KSD; do kscreen-doctor "$a" >> "$OUT/logs/ksd.log" 2>&1; sleep 1.5; done; fi
	if [ -n "${SHIFT:-}" ]; then
		# a 3D screen: the output's side by side 3D twin mode (KWIN_VIRTUAL_STEREO_MODES), as Display Settings sets it
		m=$(kscreen-doctor -j 2>/dev/null | python3 -c "
import json, sys
o = json.load(sys.stdin)['outputs'][0]
m = [m for m in o['modes'] if m.get('stereo3D') == 1]
print('output.%s.mode.%s' % (o['name'], m[0]['id']) if m else '')")
		echo "3D mode: $m" >> "$OUT/logs/ksd.log"; [ -n "$m" ] && kscreen-doctor "$m" >> "$OUT/logs/ksd.log" 2>&1; sleep 2
	fi
	kscreen-doctor -o 2>/dev/null | sed "s/\x1b\[[0-9;]*m//g" > "$OUT/outputs.txt"
	kbuildsycoca6 > "$OUT/logs/sycoca.log" 2>&1
	n=0
	while IFS= read -r file; do
		[ -n "$file" ] || continue
		n=$((n + 1)); id=$(printf '%03d' "$n")
		ps -e -o pid=,comm= | sort > "$XDG_RUNTIME_DIR/before"
		vlclines=0; [ -f "$OUT/logs/vlc.log" ] && vlclines=$(wc -l < "$OUT/logs/vlc.log")
		parecord -d rig-null.monitor --file-format=wav --format=s16le --rate=48000 --channels=2 "$OUT/rec/$id.wav" 2>/dev/null & rp=$!
		t0=$(date +%s.%N)
		if [ -n "${OPEN_WITH:-}" ]; then "$OPEN_WITH" "$file" > "$OUT/logs/open-$id.log" 2>&1 & op=$!
		else kioclient exec "$file" > "$OUT/logs/open-$id.log" 2>&1 & op=$!; fi
		sleep "${WAIT:-8}"
		python3 "$TOOLS/capture.py" "$OUT/caps/$id.png" > "$OUT/caps/$id.json" 2>> "$OUT/logs/capture.log"
		python3 "$TOOLS/kwin_windows.py" "$OUT/logs/kwin.log" > "$OUT/caps/$id-windows.json" 2>> "$OUT/logs/capture.log"
		rest=$(python3 -c "import time;print(max(0,${REC:-5}-(time.time()-$t0)))"); sleep "$rest"
		kill -INT $rp 2>/dev/null; wait $rp 2>/dev/null
		ps -e -o pid=,comm= | sort > "$XDG_RUNTIME_DIR/after"
		new=$(comm -13 "$XDG_RUNTIME_DIR/before" "$XDG_RUNTIME_DIR/after" | grep -v -E ' (ps|sort|parecord|python3|kioclient|sleep|comm)$')
		tail -n +"$((vlclines + 1))" "$OUT/logs/vlc.log" 2>/dev/null | grep -i -E 'decoder|hw|vaapi|vdpau|nvdec|cuda|chroma|using|fail|error|cannot|unsupported' | head -40 > "$OUT/logs/vlc-$id.txt"
		pic=$(python3 "$HERE/patterns.py" find "$OUT/caps/$id.png" 2>/dev/null || echo '{"found": null}')
		eyes='null'; [ -n "${SHIFT:-}" ] && eyes=$(python3 "$HERE/patterns.py" eyes "$OUT/caps/$id.png" "$SHIFT" 2>/dev/null || echo null)
		snd=$(python3 "$HERE/patterns.py" level "$OUT/rec/$id.wav" 2>/dev/null || echo '{"rms_dbfs": null}')
		python3 - "$file" "$id" "$new" "$pic" "$snd" "$eyes" "$OUT" <<'PY' >> "$OUT/rows.jsonl"
import json, sys
file, id_, new, pic, snd, eyes, out = sys.argv[1:8]
try:
    wins = [w for w in json.load(open(f"{out}/caps/{id_}-windows.json"))["windows"] if w.get("normal")]
except Exception:
    wins = []
procs = [l.split(None, 1)[1] for l in new.splitlines() if l.strip()]
row = {"id": id_, "file": file, "programs": sorted(set(procs)), "windows": [[w["caption"], w["cls"]] for w in wins],
       "picture": json.loads(pic).get("found"), "sound": json.loads(snd), "eyes": json.loads(eyes),
       "open_log": open(f"{out}/logs/open-{id_}.log").read()[-300:]}
print(json.dumps(row))
PY
		for p in $(echo "$new" | awk '{print $1}'); do kill -TERM "$p" 2>/dev/null; done
		sleep 1.5
		for p in $(echo "$new" | awk '{print $1}'); do kill -KILL "$p" 2>/dev/null; done
		kill $op 2>/dev/null; wait $op 2>/dev/null
	done < "$LIST"
	kill $kp $pp $wp $pw 2>/dev/null; sleep 1
}
export -f main
export LIST OUT HERE TOOLS OPEN_WITH
dbus-run-session -- bash -c main
rm -rf "$XDG_RUNTIME_DIR"
[ -e "$HOME/.config/vlc-stereo/vlcrc" ] && (cd "$HOME" && sha256sum .config/vlc-stereo/vlcrc) > "$OUT/vlcrc-after.sha256"
if [ "$OUT" != "$FINAL" ]; then rm -rf "$OUT/home/.cache"; mkdir -p "$FINAL"; cp -a "$OUT/." "$FINAL/"; fi
