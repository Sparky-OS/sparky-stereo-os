#!/bin/bash
# case.sh: inside the rig container, as root, one case of "a program by the clock" (queue row 602): put the piece under test in
# place, then one fresh Plasma login as the person (session.sh) that runs the case's STEPS.
# Env: CASE (results folder), RIG (this folder), LOGIN_LANG (en_US.UTF-8, pt_BR.UTF-8), STEPS (see session.sh),
#      LIGHTS_ROOT (a DESTDIR install of the Lights entry, copied over / when set), OPENRGB (session: the hardware layer's mark is
#      present, so its autostart starts OpenRGB; none: no mark; absent: OpenRGB not on the computer), SESSION_SCRIPT (an
#      openrgb-session to put in place of the published one), LACT (1: lactd as root on upstream's recorded RX 5500 XT),
#      FIXTURE (a folder with OpenRGB.json and profiles/ for the person), NO_DEVICES (1: no fixture, OpenRGB finds no lights),
#      RENDER_GID (the group of the render node).
#      LACT=2: two recorded cards (RX 5500 XT and RX 6600) under one daemon; LACT=absent: LACT taken off the computer;
#      LACT_PROFILES (names, space-separated, made in LACT through its socket); LACT_ACCESS=out: the person is not in the
#      socket's group (sudo here); STRACE=1: plasmashell runs under strace (its parent, which ptrace_scope 1 allows), the
#      trace in CASE/strace.txt; STEPS2, STEPS3: a second and third login of the same account (its home kept), in CASE/login2
#      and CASE/login3; PRECONFIG: settings written before the first login (see session.sh); EARLY, EARLY2, EARLY3: what is
#      done in that login as soon as OpenRGB's server lists its devices (see session.sh).
#      EFFECT: lights that run effects (effect-device.py's options, e.g. "--devices strip,fan"): the made-up SDK server starts
#      before the first login and lives through every login of the case, as a device keeps its mode while OpenRGB restarts; the
#      fixture's OpenRGB.json joins it as a client ("Client" "clients": 127.0.0.1 port 6743) and serves it on with "Server"
#      "all_controllers" true. Its requests and states in CASE/effect-device.jsonl. OPENRGB_PORT: OpenRGB's server on that port
#      (--server-port, through the start script's SPARKY_OPENRGB) and the instrument with it, for a stand-in on the usual one.
#      FX_PORT: the stand-in's port for the fx: steps (default 6743; 6742 when the entry talks to it directly).
#      BEFORE2, BEFORE3: a command run as root before that login (e.g. touching the file effect-device.py's
#      --answer-settings-when waits for), its output in CASE/loginN/before.txt.
set -uo pipefail
: "${CASE:?}" "${RIG:?}"
mkdir -p "$CASE"
if [ -n "${LIGHTS_ROOT:-}" ]; then cp -a "$LIGHTS_ROOT"/usr/. /usr/; echo "lights entry installed from $LIGHTS_ROOT" > "$CASE/piece.txt"; fi
if [ -n "${SESSION_SCRIPT:-}" ]; then install -m 755 "$SESSION_SCRIPT" /usr/lib/sparky-stereo-hardware/openrgb-session; echo "openrgb-session from $SESSION_SCRIPT" >> "$CASE/piece.txt"; fi
if [ -n "${OPENRGB_PORT:-}" ]; then
	# OpenRGB's server on another port, with a stand-in on its usual one (EFFECT="--port 6742 --forward PORT"): the start
	# script's own SPARKY_OPENRGB, set for the session in Plasma's environment folder; the process is still /usr/bin/openrgb
	mkdir -p /usr/local/lib/rig /etc/xdg/plasma-workspace/env
	printf '#!/bin/sh\nexec /usr/bin/openrgb --server-port %s "$@"\n' "$OPENRGB_PORT" > /usr/local/lib/rig/openrgb
	chmod 755 /usr/local/lib/rig/openrgb
	echo 'export SPARKY_OPENRGB=/usr/local/lib/rig/openrgb' > /etc/xdg/plasma-workspace/env/zz-rig-openrgb.sh
	echo "OpenRGB's server on port $OPENRGB_PORT" >> "$CASE/piece.txt"
fi
case "${OPENRGB:-session}" in
	session) mkdir -p /var/lib/sparky-stereo-hardware; : > /var/lib/sparky-stereo-hardware/openrgb-session ;;
	absent) mv /usr/bin/openrgb /usr/bin/openrgb.not-installed ;;
esac
if [ -n "${RENDER_GID:-}" ]; then groupadd -g "$RENDER_GID" hostrender 2>/dev/null; usermod -aG "$RENDER_GID" person; fi
[ "${LACT_ACCESS:-}" = out ] || usermod -aG sudo person
if [ "${STRACE:-0}" = 1 ]; then
	# the session starts /usr/bin/plasmashell by its full path; the real one keeps its name in a folder of its own
	mkdir -p /usr/local/lib/plasmashell-traced && mv /usr/bin/plasmashell /usr/local/lib/plasmashell-traced/plasmashell
	printf '#!/bin/sh\nexec strace -f -ttt -qq -o %s/strace.txt /usr/local/lib/plasmashell-traced/plasmashell "$@"\n' "$CASE" > /usr/bin/plasmashell
	chmod 755 /usr/bin/plasmashell
fi
# KWin's own platform plugin starts only in a binary whose path ends in kwin_wayland (or with KWIN_FORCE_OWN_QPA set), so the
# copy without the file capability keeps that name in a folder of its own
mkdir -p /usr/local/lib/kwin-nocap && cp /usr/bin/kwin_wayland /usr/local/lib/kwin-nocap/kwin_wayland
if [ "${LACT:-0}" = absent ]; then mv /usr/bin/lact /usr/bin/lact.not-installed; fi
if [ "${LACT:-0}" = 1 ] || [ "${LACT:-0}" = 2 ]; then
	# no real card: upstream's own recorded cards, through upstream's own test hook (the package recipe's proof does the same)
	mkdir -p /tmp/fakedrm && cp -a /lact-snapshot/. /tmp/fakedrm/
	drm=/tmp/fakedrm/rx5500xt
	if [ "$LACT" = 2 ]; then
		drm=/tmp/fakedrm/two; mkdir -p "$drm"
		cp -a /tmp/fakedrm/rx5500xt/card1 "$drm/card1"; cp -a /tmp/fakedrm/rx6600/card1 "$drm/card2"
	fi
	_LACT_DRM_SYSFS_PATH=$drm setsid lact daemon > "$CASE/lactd.log" 2>&1 &
	for i in $(seq 50); do [ -S /run/lactd.sock ] && break; sleep 0.2; done
	ls -l /run/lactd.sock > "$CASE/lactd-socket.txt" 2>&1
	for name in ${LACT_PROFILES:-}; do
		python3 -c 'import json,socket,sys; s=socket.socket(socket.AF_UNIX); s.connect("/run/lactd.sock"); s.sendall((json.dumps({"command":"create_profile","args":{"name":sys.argv[1],"base":"default"}})+"\n").encode()); print(s.recv(4096).decode().strip())' "$name" >> "$CASE/lact-profiles.txt" 2>&1
	done
fi
chown -R person:person "$CASE"
if [ -n "${EFFECT:-}" ]; then
	# shellcheck disable=SC2086 # EFFECT is a list of options
	runuser -u person -- setsid python3 -B "$RIG/effect-device.py" $EFFECT --log "$CASE/effect-device.jsonl" > "$CASE/effect-device.log" 2>&1 &
	for i in $(seq 50); do grep -q listening "$CASE/effect-device.jsonl" 2>/dev/null && break; sleep 0.1; done
fi
runuser -u person -- env CASE="$CASE" RIG="$RIG" LOGIN_LANG="${LOGIN_LANG:-en_US.UTF-8}" STEPS="${STEPS:-}" FIXTURE="${FIXTURE:-}" \
	NO_DEVICES="${NO_DEVICES:-}" SDK="${SDK:-}" SDK_PORT="${OPENRGB_PORT:-}" FX_PORT="${FX_PORT:-6743}" PRECONFIG="${PRECONFIG:-}" EARLY="${EARLY:-}" bash "$RIG/session.sh"
status=$?
n=2
for more in "${STEPS2:-}" "${STEPS3:-}"; do
	[ -n "$more" ] || break
	mkdir -p "$CASE/login$n"; chown person:person "$CASE/login$n"
	before=BEFORE$n
	if [ -n "${!before:-}" ]; then bash -c "${!before}" >> "$CASE/login$n/before.txt" 2>&1; echo "before login $n: ${!before}" >> "$CASE/piece.txt"; fi
	early=EARLY$n
	runuser -u person -- env CASE="$CASE/login$n" RIG="$RIG" LOGIN_LANG="${LOGIN_LANG:-en_US.UTF-8}" STEPS="$more" KEEP_HOME=1 \
		SDK="${SDK:-}" SDK_PORT="${OPENRGB_PORT:-}" FX_PORT="${FX_PORT:-6743}" EARLY="${!early:-}" bash "$RIG/session.sh" || status=$?
	n=$((n + 1))
done
ps -eo pid,user,comm,args > "$CASE/processes-end.txt"
chown -R "$(stat -c %u "$CASE/..")":"$(stat -c %g "$CASE/..")" "$CASE"
exit "$status"
