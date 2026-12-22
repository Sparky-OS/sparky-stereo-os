#!/bin/bash
# Row 888: the person's session as uid 1000, grown from the Cast lane's tests/loopback/session.sh (row 81): a session bus,
# PipeWire and WirePlumber, a headless Stereo KWin with one screen, the Throw daemon, then the rows (scenario.py).
# The daemon runs at /usr with KWin's own permission checks on, as an installed daemon has them (the page's rows turn the
# protocol checks off for KWin's fake input, and say so). Every line the
# daemon and KWin log carries its UTC time (QT_MESSAGE_PATTERN), so a switch can be put against the stream's bytes.
# The person's choices for two fixture sets are written before the daemon starts: a mode the set does not list
# (chosen-mode) and a codec a television is not thrown in (chosen-codec).
# Usage: session.sh OUT_DIR
set -u
OUT=${1:?out dir}
export XDG_RUNTIME_DIR=$OUT/run HOME=$OUT/home LANG=C.UTF-8
# ROWSET german (continuation 12): the person's language is German; KI18n reads LANGUAGE only beside a real UTF-8 locale
[ "${ROWSET:-all}" = german ] && export LANG=de_DE.UTF-8 LANGUAGE=de
mkdir -p "$XDG_RUNTIME_DIR" "$HOME/.config"
printf '[Daemon]\nAutolock=false\nLockOnResume=false\n' > "$HOME/.config/kscreenlockerrc"
chmod 700 "$XDG_RUNTIME_DIR"
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    exec dbus-run-session -- bash "$0" "$@"
fi
read -r MODE_ID CODEC_ID SPLIT_ID <<< "$(python3 -I /scripts/dlna-rig/fixture.py --uuid chosen-mode chosen-codec split-chosen)"
# continuation 3: the codec chosen is written as the program names it (hevc), so the sentence names the codec;
# continuation 4: a mode and a sound the set lists in two different entries (split-chosen)
printf '[Device][%s]\nMode=3840x2160@30\n\n[Device][%s]\nCodec=hevc\n\n[Device][%s]\nMode=1920x1080@30\nSound=ac3-5.1\n' \
    "$MODE_ID" "$CODEC_ID" "$SPLIT_ID" > "$HOME/.config/sparky-stereo-throwrc"
export QT_MESSAGE_PATTERN='%{time yyyy-MM-ddThh:mm:ss.zzz}Z %{if-category}%{category}: %{endif}%{message}'
pipewire > "$OUT/pipewire.log" 2>&1 &
for i in $(seq 1 50); do [ -S "$XDG_RUNTIME_DIR/pipewire-0" ] && break; sleep 0.1; done
wireplumber > "$OUT/wireplumber.log" 2>&1 &
python3 -I /recipe/tests/loopback/notifications.py "$OUT/notifications.jsonl" > "$OUT/notifications.log" 2>&1 &
sleep 1
if [ "${ROWSET:-all}" = twoenc ] || [ "${ROWSET:-all}" = remake ] || [ "${ROWSET:-all}" = resize ] || [ "${ROWSET:-all}" = told ] || [ "${ROWSET:-all}" = gone ] || [ "${ROWSET:-all}" = codec ]; then
    # step 5 (twoenc) and the NVENC remake alone (remake): no daemon; KWin's checks off, since no desktop file names the harness (it measures KPipeWire, not permissions)
    CHECKS=1
    {
        echo "rig scripts: ${RIG_COMMIT:-unknown}"
        sha256sum /scripts/twoenc/* /build2/twoenc-build/twoenc /build2/eyes-client 2> /dev/null
    } > "$OUT/rig.txt"
    echo "${RIG_COMMIT:-}" > "$OUT/kwin.log"
    KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 QT_LOGGING_RULES='kwin_screencast.debug=true;kwin_core.debug=false' \
        kwin_wayland --virtual --output-count 1 --width 1280 --height 720 --socket=w0 >> "$OUT/kwin.log" 2>&1 &
    for i in $(seq 1 100); do [ -S "$XDG_RUNTIME_DIR/w0" ] && break; sleep 0.1; done
    export WAYLAND_DISPLAY=w0
    sleep 2
    echo "rows $ROWS, rowset $ROWSET, encoder ${ENCODER:-libx264}: no daemon, KWin permission checks off" > "$OUT/session.txt"
    bash /scripts/twoenc/session-$ROWSET.sh "$OUT"
    RC=$?
    echo "$ROWSET exit $RC" >> "$OUT/session.txt"
    kill $(jobs -p) 2> /dev/null
    wait 2> /dev/null
    exit $RC
fi
# every daemon the rows run is at /usr, where its desktop file names it, so KWin's permission checks are on
DAEMON=/usr/lib/x86_64-linux-gnu/libexec/sparky-stereo-throwd
CLI=/usr/bin/sparky-stereo-throw
CHECKS=
{
    echo "rig scripts: ${RIG_COMMIT:-unknown}"
    sha256sum /scripts/dlna-rig/*.sh /scripts/dlna-rig/*.py /scripts/dlna-rig/*.c /scripts/dlna-rig/*.cpp /build2/write-fault.so /scripts/readback.py /scripts/eyes.py /scripts/hide-registry.c /build2/hide-registry.so 2> /dev/null
} > "$OUT/rig.txt"
echo "${RIG_COMMIT:-}" > "$OUT/kwin.log"
echo "${RIG_COMMIT:-}" > "$OUT/throwd.log"
# continuation 4, the page (ROWSET page, nosearch): a larger screen for System Settings' page, KWin's screenshots without a
# prompt, its scripting log, and its fake input for the keyboard rows and the window's shortcut, which need KWin's protocol checks off: the
# page's rows measure the page, the daemon's permissions are proved by the other row sets
KWIN_SIZE=(--width 1280 --height 720)
if [ "${ROWSET:-all}" = overlap ]; then
    export WAYLAND_DEBUG=server
fi
if [ "${ROWSET:-all}" = page ] || [ "${ROWSET:-all}" = nosearch ] || [ "$ROWSET" = recovery ] || [ "$ROWSET" = noanswer ] || [ "$ROWSET" = encoder ] || [ "$ROWSET" = midencoder ] || [ "$ROWSET" = german ]; then
    KWIN_SIZE=(--width 1600 --height 1000)
    export KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1
    CHECKS=1
fi
if [ -n "$CHECKS" ]; then
    KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 QT_LOGGING_RULES='kwin_screencast.debug=true;kwin_core.debug=false;kwin_scripting.debug=true' \
        kwin_wayland --virtual --output-count 1 "${KWIN_SIZE[@]}" --socket=w0 >> "$OUT/kwin.log" 2>&1 &
else
    QT_LOGGING_RULES='kwin_screencast.debug=true;kwin_core.debug=false;kwin_scripting.debug=true' \
        kwin_wayland --virtual --output-count 1 "${KWIN_SIZE[@]}" --socket=w0 >> "$OUT/kwin.log" 2>&1 &
fi
echo "$!" > "$OUT/kwin.pid"
for i in $(seq 1 100); do [ -S "$XDG_RUNTIME_DIR/w0" ] && break; sleep 0.1; done
export WAYLAND_DISPLAY=w0
sleep 2
unset WAYLAND_DEBUG
if [ "${ROWSET:-all}" = overlap ]; then
    GDBRUN_TRACE=(env WAYLAND_DEBUG=client)
else
    GDBRUN_TRACE=()
fi
# row U1 (ROWSET unreadable): the daemon alone gets scripts/hide-registry.c, which hides KWin's output device registry from it
PRELOAD=
if [ "$ROWSET" = recovery ]; then
    gcc -O2 -Wall -Werror -shared -fPIC /scripts/dlna-rig/dispatch-error.c -o "$OUT/dispatch-error.so" -ldl || exit 42
    PRELOAD=$OUT/dispatch-error.so
fi
[ "${ROWSET:-all}" = unreadable ] && PRELOAD=/build2/hide-registry.so
# row F1 (ROWSET remakefail, continuation 3): one video encoder open fails while the marker exists (scripts/fail-open.c)
[ "${ROWSET:-all}" = remakefail ] && PRELOAD=/build2/fail-open.so
# row F6 (ROWSET rotatefail, continuation 8): the same, for the encoder rebuilt when the network screen turns
[ "${ROWSET:-all}" = rotatefail ] && PRELOAD=/build2/fail-open.so
# rows E14 and E15 (ROWSET midencoder, continuation 10): the video filter of the running Throw fails once
[ "${ROWSET:-all}" = midencoder ] && PRELOAD=/build2/fail-open.so
# rows NL1 to NL3 (ROWSET newlogin): no H.264 encoder is found while the marker exists (scripts/fail-open.c); it is there before
# the daemon starts, as on a computer without the encoder
if [ "${ROWSET:-all}" = newlogin ]; then
    gcc -O2 -Wall -Wextra -shared -fPIC /scripts/fail-open.c -o "$OUT/fail-open.so" -ldl $(pkg-config --cflags --libs libavcodec libavfilter) || exit 42
    PRELOAD=$OUT/fail-open.so
    export HIDE_H264_MARKER="$OUT/ctl/hide-h264"
    touch "$HIDE_H264_MARKER"
fi
export FAIL_FILTER_MARKER="$OUT/ctl/fail-next-filter"
# the page's row Q13 (ROWSET nosearch, continuation 4): GUPnP's context manager cannot be made (scripts/page/no-gupnp.c)
[ "${ROWSET:-all}" = nosearch ] && PRELOAD=/build2/no-gupnp.so
export FAIL_OPEN_MARKER="$OUT/ctl/fail-next-video-open"
# GDB=1: the daemon under gdb, which prints every thread's stack if a signal stops it (the rig keeps --ulimit core=1, so
# no core is written); gdb's own lines go to the daemon's log
GDBRUN=()
[ -n "${GDB:-}" ] && GDBRUN=(gdb -q -batch -ex "set pagination off" -ex "set disable-randomization off" \
    -ex "handle SIGPIPE nostop noprint pass" -ex "handle SIG32 SIG33 SIG34 SIG35 nostop noprint pass" -ex run \
    -ex "info registers rip" -ex "thread apply all bt" -ex kill --args)
# Only the daemon lacks a desktop. The rig session still owns w0.
case "$ROWSET" in
  x11) GDBRUN_TRACE=(env -u WAYLAND_DISPLAY -u WAYLAND_SOCKET DISPLAY=:98 XDG_SESSION_TYPE=x11) ;;
  write-*|refuse-*|words) PRELOAD=/build2/write-fault.so ;;
  nodesktop) GDBRUN_TRACE=(env -u WAYLAND_DISPLAY -u WAYLAND_SOCKET) ;;
  missingdisplay) GDBRUN_TRACE=(env WAYLAND_DISPLAY=missing-display) ;;
esac
# CONVERSION=processor (run.sh): NVENC's pictures converted on the processor, no remake
if [ "${CONVERSION:-}" = processor ]; then export KPIPEWIRE_NVENC_CONVERSION=processor; fi
# ENCODER=auto: KPipeWire's own order; SMALL_FAILS=1: its small NVENC session cannot be opened
FORCE=(KPIPEWIRE_FORCE_ENCODER=${ENCODER:-libx264}); [ "${ENCODER:-}" = auto ] && FORCE=()
if [ -n "${SMALL_FAILS:-}" ]; then
    PRELOAD=/build2/fail-open.so
    FORCE+=(FAIL_OPEN_SIZE=256x144 FAIL_OPEN_EVERY=1 FAIL_OPEN_MARKER="$OUT/ctl/small-fails")
    touch "$OUT/ctl/small-fails"
fi
if [ "${ROWSET:-all}" = german ]; then
    # no daemon by hand and nothing of the rig in its environment: the desktop's start gives the bus its environment, and the
    # bus starts the installed service when its name is first asked for (the same program its systemd unit runs)
    dbus-update-activation-environment --all
    dbus-send --session --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.StartServiceByName \
        string:org.sparky.Throw uint32:0 > "$OUT/activation.txt" 2>&1
else
env LD_PRELOAD=$PRELOAD "${FORCE[@]}" QT_LOGGING_RULES="org.sparky.throw.debug=true;kpipewire_record_logging.debug=true" "${GDBRUN_TRACE[@]}" "${GDBRUN[@]}" "$DAEMON" >> "$OUT/throwd.log" 2>&1 &
fi
COPY=${!:-}
for i in $(seq 1 150); do dbus-send --session --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.NameHasOwner string:org.sparky.Throw 2> /dev/null | grep -q true && break; sleep 0.2; done
OWNER=$(dbus-send --session --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.GetConnectionUnixProcessID \
    string:org.sparky.Throw 2> /dev/null | awk '/uint32/ {print $2}')
[ "${ROWSET:-all}" = german ] && COPY=$OWNER
echo "rows $ROWS, rowset ${ROWSET:-all}, encoder ${ENCODER:-libx264}, network ${NET:-start}: daemon $DAEMON (pid $COPY, owner of org.sparky.Throw: pid ${OWNER:-none}), command $CLI, KWin permission checks $([ -n "$CHECKS" ] && echo off || echo on)" > "$OUT/session.txt"
echo "${OWNER:-}" > "$OUT/daemon.pid"
PARENT=$(awk '{print $4}' "/proc/${OWNER:-0}/stat" 2> /dev/null)
if [ "${OWNER:-}" != "$COPY" ] && ! { [ -n "${GDB:-}" ] && [ "$PARENT" = "$COPY" ]; }; then
    echo "refusing to run the rows: org.sparky.Throw is not owned by this session's daemon" >> "$OUT/session.txt"
    kill $(jobs -p) 2> /dev/null
    wait 2> /dev/null
    exit 99
fi
# the session's daemon is watched to the end: if it dies, D-Bus starts another (without the session's environment), and
# rows after that would be answered by it; the death is written down and the run fails
RESTARTS=; case ${ROWSET:-all} in page | newlogin) RESTARTS=1 ;; esac
# (the page's rows and the new login's restart the daemon on purpose, rows Q9 and NL3: there the scenario keeps daemon.pid and says each restart)
if [ -z "$RESTARTS" ]; then
(
    while kill -0 "$OWNER" 2> /dev/null; do sleep 0.5; done
    echo "the session's daemon (pid $OWNER) is gone $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$OUT/times.txt"
) &
fi
python3 -I /scripts/dlna-rig/scenario.py "$OUT" "$CLI" "$ROWS"
RC=$?
echo "scenario exit $RC" >> "$OUT/session.txt"
[ -n "$RESTARTS" ] && OWNER=$(cat "$OUT/daemon.pid")
if kill -0 "$OWNER" 2> /dev/null; then
    echo "the session's daemon (pid $OWNER) was alive at the end of the rows" >> "$OUT/session.txt"
else
    echo "FAIL: the session's daemon (pid $OWNER) died during the rows ($(grep "is gone" "$OUT/times.txt" | tail -1)); later rows were answered by another" >> "$OUT/session.txt"
    RC=1
fi
# Q9 and NL3 replace the daemon outside this shell's job list. Stop it before KWin.
if [ -n "$RESTARTS" ] && [ -n "$OWNER" ]; then
    kill "$OWNER" 2>/dev/null
    for i in $(seq 1 30); do kill -0 "$OWNER" 2>/dev/null || break; sleep .1; done
elif [ -z "${GDB:-}" ] && kill -0 "$OWNER" 2> /dev/null; then
    # the daemon is stopped as its unit stops it, SIGTERM, and must end within 10 s: a process that holds an NVENC session
    # at its exit had not ended after 20 s (NVIDIA's video library waits for it in its own exit handler; row 888, continuation 8)
    # this shell's own child stays a zombie until it is waited for, so its state is read, not kill -0
    running() { [ -e "/proc/$OWNER" ] && [ "$(awk '{print $3}' "/proc/$OWNER/stat" 2> /dev/null)" != Z ]; }
    kill -TERM "$OWNER"
    for i in $(seq 1 100); do running || break; sleep .1; done
    if running; then
        echo "FAIL: the session's daemon (pid $OWNER) still ran 10 s after SIGTERM" >> "$OUT/session.txt"
        RC=1
    else
        st=; [ "$ROWSET" != german ] && [ "$OWNER" = "$COPY" ] && { st=0; wait "$OWNER" 2> /dev/null || st=$?; st=", exit $st"; }
        echo "the session's daemon (pid $OWNER) ended within 10 s of SIGTERM$st" >> "$OUT/session.txt"
    fi
fi
kill $(jobs -p) 2> /dev/null
wait 2> /dev/null
# Include teardown. Only the deliberate fault should end the connection.
deaths=$(grep -c 'the Wayland connection ended' "$OUT/throwd.log")
expected=0
[ "$ROWSET" = recovery ] && expected=1
echo "Wayland disconnects: $deaths (expected $expected)" >> "$OUT/session.txt"
if [ "$deaths" != "$expected" ]; then
    echo "VERDICT: FAIL (Wayland disconnects: $deaths, expected $expected)" >> "$OUT/scenario.log"
    RC=1
fi
exit $RC
