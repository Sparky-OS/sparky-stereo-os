#!/bin/bash
# cases-idle.sh WHICH [SECONDS]: what plasmashell does with the pop-up closed and nobody touching it (queue row 602, finding 1a),
# under strace (IMAGE must carry strace: tray602-rig:m2). WHICH: base (no entry), red (LIGHTS_DIR of the m1 build), green (the m2
# build); four states each: ready (OpenRGB with its server and two lights), notrunning (no OpenRGB), noserver (OpenRGB started by
# the published start script, without its server), nolights (OpenRGB with its server, no lights found); "animate" adds ready with an
# SDK client changing every LED 30 times a second (an effect), the trap: OpenRGB sends every client a notice for every change;
# "lact" is ready with LACT's daemon running on one recorded card (the other states have no LACT daemon: its socket is absent).
# TRACE=1 (default): the cases are idle-WHICH-STATE, under strace, for the system calls; TRACE=0: wake-WHICH-STATE, without strace,
# for the wake-ups (a traced thread stops at every call, so its context switches count the tracer, not the program).
# Env: RED_DIR, GREEN_DIR (DESTDIR installs of the m1 and m2 builds, or the staged packages unpacked), GREEN_SESSION_SCRIPT (the
# openrgb-session under test, in SESSION_SCRIPT_DIR), STATES (the states to run, default all: ready notrunning noserver nolights
# animate lact), TAG (added to the case names, for a rerun beside the first).
# Then: python3 idle.py report $OUT/idle-* $OUT/wake-* (the table: wake-ups and system calls per minute).
set -u
RC=$(dirname "$0")/run-case.sh
WHICH=${1:?base, red or green}; SECS=${2:-180}
D="move:960,540 key:28 wait:2"
M="wait:20 move:300,300 wait:2 measure:$SECS shot:end"
case "$WHICH" in
	base) L=(); S=SESSION_SCRIPT=openrgb-session-server ;;
	red) L=(LIGHTS=1); S=SESSION_SCRIPT=openrgb-session-server; export LIGHTS_DIR=${RED_DIR:?} ;;
	green) L=(LIGHTS=1); S=SESSION_SCRIPT=${GREEN_SESSION_SCRIPT:-openrgb-session-m2}; export LIGHTS_DIR=${GREEN_DIR:?} ;;
	*) echo "base, red or green" >&2; exit 2 ;;
esac
if [ "${TRACE:-1}" = 1 ]; then P=idle; G=(STRACE=1); else P=wake; G=(); fi
P=$P${TAG:-}
STATES=" ${STATES:-ready notrunning noserver nolights animate lact} "
want() { case "$STATES" in *" $1 "*) return 0 ;; *) return 1 ;; esac; }
G+=(LOGIN_LANG=en_US.UTF-8 "${L[@]}")
want ready && bash "$RC" "$P-$WHICH-ready" "${G[@]}" OPENRGB=session "$S" "STEPS=wait:4 $D until-sdk:30 $M sdk:sdk"
want notrunning && bash "$RC" "$P-$WHICH-notrunning" "${G[@]}" OPENRGB=none "STEPS=wait:4 $M"
# the rig's own start script (the published sparky-stereo-hardware, 0.1.45 in tray602-rig:m2) starts OpenRGB without --server
want noserver && bash "$RC" "$P-$WHICH-noserver" "${G[@]}" OPENRGB=session "STEPS=wait:4 $D wait:10 $M proc:proc"
want nolights && bash "$RC" "$P-$WHICH-nolights" "${G[@]}" OPENRGB=session NO_DEVICES=1 "$S" "STEPS=wait:4 $D until-sdk:30 $M sdk:sdk"
want lact && bash "$RC" "$P-$WHICH-lact" "${G[@]}" OPENRGB=session LACT=1 LACT_PROFILES="Quiet Gaming" "$S" "STEPS=wait:4 $D until-sdk:30 $M sdk:sdk lact:lact"
if [ "${ANIMATE:-1}" = 1 ] && [ "$WHICH" != base ] && want animate; then
	bash "$RC" "$P-$WHICH-animate" "${G[@]}" OPENRGB=session "$S" "STEPS=wait:4 $D until-sdk:30 wait:20 move:300,300 animate:$((SECS + 30)):30 wait:2 measure:$SECS shot:end sdk:sdk"
fi
