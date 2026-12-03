#!/bin/bash
# case.sh: inside the rig container, as root, one case of "a program by the clock" (queue row 602): put the piece under test in
# place, then one fresh Plasma login as the person (session.sh) that runs the case's STEPS.
# Env: CASE (results folder), RIG (this folder), LOGIN_LANG (en_US.UTF-8, pt_BR.UTF-8), STEPS (see session.sh),
#      LIGHTS_ROOT (a DESTDIR install of the Lights entry, copied over / when set), OPENRGB (session: the hardware layer's mark is
#      present, so its autostart starts OpenRGB; none: no mark; absent: OpenRGB not on the computer), SESSION_SCRIPT (an
#      openrgb-session to put in place of the published one), LACT (1: lactd as root on upstream's recorded RX 5500 XT),
#      FIXTURE (a folder with OpenRGB.json and profiles/ for the person), NO_DEVICES (1: no fixture, OpenRGB finds no lights),
#      RENDER_GID (the group of the render node).
set -uo pipefail
: "${CASE:?}" "${RIG:?}"
mkdir -p "$CASE"
if [ -n "${LIGHTS_ROOT:-}" ]; then cp -a "$LIGHTS_ROOT"/usr/. /usr/; echo "lights entry installed from $LIGHTS_ROOT" > "$CASE/piece.txt"; fi
if [ -n "${SESSION_SCRIPT:-}" ]; then install -m 755 "$SESSION_SCRIPT" /usr/lib/sparky-stereo-hardware/openrgb-session; echo "openrgb-session from $SESSION_SCRIPT" >> "$CASE/piece.txt"; fi
case "${OPENRGB:-session}" in
	session) mkdir -p /var/lib/sparky-stereo-hardware; : > /var/lib/sparky-stereo-hardware/openrgb-session ;;
	absent) mv /usr/bin/openrgb /usr/bin/openrgb.not-installed ;;
esac
if [ -n "${RENDER_GID:-}" ]; then groupadd -g "$RENDER_GID" hostrender 2>/dev/null; usermod -aG "$RENDER_GID" person; fi
usermod -aG sudo person
# KWin's own platform plugin starts only in a binary whose path ends in kwin_wayland (or with KWIN_FORCE_OWN_QPA set), so the
# copy without the file capability keeps that name in a folder of its own
mkdir -p /usr/local/lib/kwin-nocap && cp /usr/bin/kwin_wayland /usr/local/lib/kwin-nocap/kwin_wayland
if [ "${LACT:-0}" = 1 ]; then
	# no real card: upstream's own recorded card, through upstream's own test hook (the package recipe's proof does the same)
	mkdir -p /tmp/fakedrm && cp -a /lact-snapshot/. /tmp/fakedrm/
	_LACT_DRM_SYSFS_PATH=/tmp/fakedrm/rx5500xt setsid lact daemon > "$CASE/lactd.log" 2>&1 &
	for i in $(seq 50); do [ -S /run/lactd.sock ] && break; sleep 0.2; done
	ls -l /run/lactd.sock > "$CASE/lactd-socket.txt" 2>&1
fi
chown -R person:person "$CASE"
runuser -u person -- env CASE="$CASE" RIG="$RIG" LOGIN_LANG="${LOGIN_LANG:-en_US.UTF-8}" STEPS="${STEPS:-}" FIXTURE="${FIXTURE:-}" \
	NO_DEVICES="${NO_DEVICES:-}" SDK="${SDK:-}" bash "$RIG/session.sh"
status=$?
ps -eo pid,user,comm,args > "$CASE/processes-end.txt"
chown -R "$(stat -c %u "$CASE/..")":"$(stat -c %g "$CASE/..")" "$CASE"
exit "$status"
