#!/bin/bash
# The person's session in the container: PipeWire, WirePlumber, KWin's virtual backend at 1280x720, a full-screen picture
# that turns red and blue every 300 ms until /tmp/still exists, then the program under test (run.sh says which). Every frame
# an encoder accepts is printed by trace.so ("FRAME <time> <codec> <width> <height> <encoder>"). CONVERSION=processor (from run.sh)
# has KPipeWire convert NVENC's pictures on the processor (KPIPEWIRE_NVENC_CONVERSION), so its encoder is never remade.
set -eu
cd /tmp/home
export QT_MESSAGE_PATTERN='%{time yyyy-MM-ddThh:mm:ss.zzz}Z %{if-category}%{category}: %{endif}%{message}'
export KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1
export QT_LOGGING_RULES='kpipewire_record_logging.debug=true;org.kde.krdp*.debug=true;kwin_screencast.debug=true'
trap 'cat /sys/fs/cgroup/cpu.stat >/out/cpu.stat; jobs -pr | xargs -r kill 2>/dev/null || true' EXIT
pipewire >/out/pw.log 2>&1 &
sleep .5
wireplumber >/out/wp.log 2>&1 &
# the kinds gone and gonerec need a second screen, for the streamed one can then be turned off
screens=1; case $1 in gone|gonerec) screens=2 ;; esac
kwin_wayland --virtual --no-lockscreen --output-count $screens --width 1280 --height 720 --socket=w0 >/out/kwin.log 2>&1 &
for i in $(seq 1 100); do test -S "$XDG_RUNTIME_DIR/w0" && break; sleep .1; done
export WAYLAND_DISPLAY=w0 QT_QPA_PLATFORM=wayland
/tmp/surface > /out/surface.log 2>&1 &
sleep 2
function mark_stage() { echo "$(date +%s.%N) $*" |tee -a /out/times; }
# waits up to $2 s for the process $1 to end: 0 when it ended
gone_within() { for i in $(seq 1 $(($2 * 10))); do kill -0 "$1" 2>/dev/null || return 0; sleep .1; done; return 1; }
# how the program under test ($1) ended within $2 s: "exit N" in term.txt and the mark $3_ended, or "running", the mark
# $3_running, its threads in threads.txt and a SIGKILL. Every kind ends through here, so none can pass on an abort
how_ended() {
  local rc=0 t
  if gone_within "$1" "$2"; then wait "$1" || rc=$?; mark_stage "$3_ended"; echo "exit $rc" > /out/term.txt; return; fi
  mark_stage "$3_running"; echo running > /out/term.txt
  for t in /proc/$1/task/*; do echo "$(cat $t/comm): $(cat $t/wchan 2>/dev/null)"; done > /out/threads.txt 2>&1 || true
  kill -KILL "$1"
}
if [ "${CARD:-}" = none ]; then
  # no NVIDIA card in the container; VA-API refused too, so KPipeWire's own order of encoders comes to NVENC
  export LIBVA_DRIVER_NAME=refused-by-the-rig
  ls /dev/nvidia* /dev/dri > /out/devices 2>&1 || true
fi
if [ -n "${HOLD:-}" ]; then
  /tmp/hold-sessions "$HOLD" > /out/hold.log 2>&1 &
  for i in $(seq 1 200); do grep -q '^HOLDING' /out/hold.log && break; sleep .1; done
  grep '^HOLDING' /out/hold.log || { echo "FAIL the sessions were not held: $(tail -1 /out/hold.log)"; exit 1; }
fi
if [ "$1" = spectacle ] || [ "$1" = close ] || [ "$1" = gonerec ]; then
  mark_stage launch
  [ "$1" != close ] || ENCODER=${ENCODER:-h264_nvenc}
  # libx264 unless ENCODER names another (h264_nvenc: a recording that opens NVIDIA's encoder, then Spectacle must end)
  # GDB=1: under gdb, which prints every thread's stack if a signal stops it (close with CLOSE=quit; a SIGTERM reaches gdb)
  recorder_cmd=(env LD_PRELOAD=/tmp/trace.so KPIPEWIRE_FORCE_ENCODER=${ENCODER:-libx264} spectacle -b -n -R screen -o /tmp/home/video.mp4)
  [ -z "${GDB:-}" ] || recorder_cmd=(gdb -q -batch -nx -ex "set pagination off" -ex "set environment LD_PRELOAD /tmp/trace.so" -ex "set environment KPIPEWIRE_FORCE_ENCODER ${ENCODER:-libx264}" -ex "handle SIG32 SIG33 SIG34 SIG35 nostop noprint pass" -ex run -ex bt -ex kill --args spectacle -b -n -R screen -o /tmp/home/video.mp4)
  "${recorder_cmd[@]}" >/out/spectacle.log 2>&1 &
  recorder=$!
  # gdb reads the libraries' symbols first
  if [ -n "${GDB:-}" ]; then sleep 15; else sleep 2; fi
  # Return starts the recording. On a loaded machine Spectacle's window can be later than the first press, which then goes
  # to the picture behind it: pressed again every 3 s until a frame is accepted (a press during a recording does nothing)
  for try in 1 2 3 4 5 6; do
    /fakeinput k:28 >>/out/key.log 2>&1
    for i in $(seq 1 30); do grep -q '^FRAME ' /out/spectacle.log && break 2; sleep .1; done
  done
  grep -q '^FRAME ' /out/spectacle.log || { echo 'FAIL no Spectacle frame'; exit 1; }
  mark_stage first
  if [ "$1" = close ]; then
    sleep 4
    mark_stage close
    if [ "${CLOSE:-quit}" = term ]; then kill -TERM $recorder
    else timeout 5 dbus-send --session --print-reply --dest=org.kde.spectacle /MainApplication org.qtproject.Qt.QCoreApplication.quit > /out/quit.log 2>&1 || echo "quit exit $?" >> /out/quit.log; fi
    how_ended $recorder "${STOP_WAIT:-90}" recorder
    ls -l /tmp/home/video.mp4 || true
    ffprobe -v error -select_streams v -count_frames -show_entries stream=codec_name,duration,nb_read_frames -of json /tmp/home/video.mp4 > /out/record.json 2> /out/record.err || true
    python3 -I /test/verify.py close
    exit
  fi
  if [ "$1" = gonerec ]; then
    # the recorded screen is turned off: the compositor ends its stream. What the recorder does by itself in 15 s, with no stop
    sleep 5
    mark_stage screen_off
    kscreen-doctor output.Virtual-0.disable >> /out/kscreen.log 2>&1 || echo "kscreen-doctor disable exit $?" >> /out/kscreen.log
    until=$(($(date +%s) + 15))
    while [ $(date +%s) -lt $until ]; do ffprobe -v error -select_streams v -show_entries stream=codec_name -of csv=p=0 /tmp/home/video.mp4 2> /dev/null | grep -q . && { mark_stage file_readable; break; }; sleep .2; done
    if kill -0 $recorder 2>/dev/null; then mark_stage finish; timeout 5 spectacle -b -n -R screen >>/out/stop.log 2>&1 || true; fi
    how_ended $recorder 12 recorder
    # the file as the program left it
    ls -l /tmp/home/video.mp4 >> /out/kscreen.log 2>&1 || true
    ffprobe -v error -select_streams v -count_frames -show_entries stream=codec_name,duration,nb_read_frames -of json /tmp/home/video.mp4 > /out/record.json 2> /out/record.err || true
    python3 -I /test/verify.py gonerec
    exit
  fi
  sleep "${RECORD_S:-10}"
  mark_stage finish
  timeout 5 spectacle -b -n -R screen >>/out/stop.log 2>&1 || true
  # Spectacle ends once its recording is written; one still running 12 s after the stop is recorded and then killed
  how_ended $recorder 12 recorder
  ls -l /tmp/home /tmp/home/Videos || true
  ffprobe -v error -select_streams v -count_frames -show_entries stream=codec_name,duration,width,height,nb_read_frames -of json /tmp/home/video.mp4 > /out/record.json
  ffmpeg -v error -xerror -i /tmp/home/video.mp4 -vf 'fps=4,scale=1:1' -pix_fmt rgb24 -f rawvideo /out/pixels
  python3 -I /test/verify.py spectacle
  exit
fi
enc=libx264
case $1 in remake|noremake|resize|two|keeperfail|term|midway) enc=h264_nvenc ;; esac
# another encoder forced (ENCODER=libx264): a run the check of the frames' own encoder must fail on
case ${ENCODER:-auto} in auto) ;; *) enc=$ENCODER ;; esac
if [ "$1" = noremake ] || [ "$1" = keeperfail ] || [ "$1" = midway ] || [ "${CONVERSION:-}" = processor ]; then export KPIPEWIRE_NVENC_CONVERSION=processor; fi
# the encoder forced, unless ENCODER=auto lets KPipeWire choose; fail-open.so refuses the first open at FAIL_OPEN's size
# (every one with FAIL_OPEN_EVERY)
force=(KPIPEWIRE_FORCE_ENCODER=$enc)
[ "${ENCODER:-}" != auto ] || force=()
preload=/tmp/trace.so
if [ -n "${FAIL_OPEN:-}" ]; then
  preload=/tmp/trace.so:/tmp/fail-open.so
  export FAIL_OPEN_SIZE=$FAIL_OPEN FAIL_OPEN_MARKER=/tmp/fail-open-marker FAIL_OPEN_EVERY=${FAIL_OPEN_EVERY:-}
  touch "$FAIL_OPEN_MARKER"
fi
if [ "$1" = midway ]; then
  # KPipeWire's own order; the video filter fails once when /tmp/fail-filter exists
  force=() preload=/tmp/trace.so:/tmp/fail-open.so PANEL=1
  export FAIL_FILTER_MARKER=/tmp/fail-filter
fi
Xvfb :91 -screen 0 1280x720x24 -nolisten tcp >/out/xvfb.log 2>&1 &
# the second client of the kind "two" has a display of its own
[ "$1" != two ] || Xvfb :92 -screen 0 1280x720x24 -nolisten tcp >/out/xvfb2.log 2>&1 &
token=$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')
openssl req -x509 -newkey rsa:2048 -nodes -subj /CN=localhost -addext subjectAltName=IP:127.0.0.1 -days 1 -keyout /tmp/local.key -out /tmp/local.crt >/dev/null 2>&1
mark_stage server
server_cmd=(krdpserver)
if [ -n "${GDB:-}" ]; then
  # the fault is caught in the container and its backtrace written to krdp.log; nothing reaches the host's crash handler
  # the server's own environment is set inside gdb, so gdb itself runs without the preloaded libraries
  server_cmd=(gdb -batch -nx -ex 'set pagination off' -ex 'handle SIGPIPE nostop noprint pass' -ex "set environment LD_PRELOAD $preload")
  [ "${#force[@]}" = 0 ] || server_cmd+=(-ex "set environment KPIPEWIRE_FORCE_ENCODER $enc")
  server_cmd+=(-ex run -ex 'info threads' -ex 'thread apply all bt 30' -ex 'bt full 12' -ex 'x/8i $pc-16' -ex 'info sharedlibrary' --args krdpserver)
  force=() preload=
fi
# the first screen, or a headset's panel, whose encoder KRdp's journal names
screen=(--monitor 0)
if [ -n "${PANEL:-}" ]; then
  echo '{"version":1,"identity":"rig-panel","name":"Rig panel","width":1280,"height":720,"refreshMilliHz":60000,"widthMm":140,"heightMm":70,"splitEye":false,"scale":1.0,"lensProfile":""}' > /tmp/panel.json
  screen=(--panel-descriptor /tmp/panel.json)
fi
env "${force[@]}" LD_PRELOAD=$preload "${server_cmd[@]}" --certificate /tmp/local.crt --certificate-key /tmp/local.key --plasma "${screen[@]}" --address 127.0.0.1 --username test --password "$token" >/out/krdp.log 2>&1 &
server=$!
sleep 2
kill -0 $server
DISPLAY=:91 xfreerdp /v:127.0.0.1 /u:test /p:"$token" /cert:tofu /gfx:AVC420 /size:1280x720 /f -clipboard /log-level:WARN > /out/xfreerdp.log 2>&1 &
client=$!
[ "$1" = two ] || unset token
if [ "$1" = keeperfail ] && [ "${ENCODER:-}" != auto ]; then
  # the small session cannot be opened, so with NVENC forced no stream can start and no frame is awaited: 20 s of what the
  # server says and does, then the server must still run
  mark_stage moving
  sleep 20
  mark_stage end
  if ! kill -0 $server 2>/dev/null; then rc=0; wait $server || rc=$?; echo "FAIL the server ended: server exited $rc"; exit 1; fi
  : > /out/pixels
  mark_stage term
  kill -TERM $server
  how_ended $server "${STOP_WAIT:-90}" term
  python3 -I /test/verify.py keeperfail
  exit
fi
for i in $(seq 1 160); do grep -q '^FRAME ' /out/krdp.log && break; kill -0 $client && kill -0 $server || break; sleep .1; done
grep -q '^FRAME ' /out/krdp.log || { echo 'FAIL no KRdp frame'; exit 1; }
grab_display=:91
if [ "$1" = two ]; then
  # A second client on its own display as soon as the first client's first frame is accepted: the server then encodes
  # two streams, each with its own NVENC session. The first client stays until its end mark; the second is the one judged.
  mark_stage client_b
  DISPLAY=:92 xfreerdp /v:127.0.0.1 /u:test /p:"$token" /cert:tofu /gfx:AVC420 /size:1280x720 /f -clipboard /log-level:WARN > /out/xfreerdp-b.log 2>&1 &
  client_a=$client client=$!
  unset token
  grab_display=:92
elif [ -z "${TERM_AT:-}" ]; then
  sleep 2
fi
mark_stage moving
ffmpeg -v error -f x11grab -framerate 5 -video_size 80x80 -i $grab_display+300,200 -vf scale=1:1 -pix_fmt rgb24 -f rawvideo /out/pixels > /out/grab.log 2>&1 &
grab=$!
alive() { kill -0 $server 2>/dev/null && kill -0 $client 2>/dev/null && kill -0 $grab 2>/dev/null; }
# says which process ended before the end mark, with the server's exit status (under gdb, gdb's own: the signal and the
# backtrace are in krdp.log), and ends the run as failed
ended() {
  if ! kill -0 $server 2>/dev/null; then
    rc=0; wait $server || rc=$?
    if [ -n "${GDB:-}" ]; then echo "FAIL the server ended before the end mark under gdb; its backtrace is in krdp.log"
    else echo "FAIL the server ended before the end mark: server exited $rc"; fi
    python3 -I /test/verify.py times
  elif ! kill -0 $client 2>/dev/null; then echo "FAIL the client ended before the end mark"
  else echo "FAIL the screen sampler ended before the end mark"; fi
  exit 1
}
if [ "$1" = remake ]; then
  for i in $(seq 1 50); do sleep 1; alive || break; grep -q 'remaking the encoder' /out/krdp.log && break; done
  mark_stage check_remake
  sleep 8
elif [ "$1" = noremake ] || [ "$1" = keeperfail ]; then
  # past the point where the published library died with the remake (74 accepted frames, about 10.7 s), with no remake
  sleep 18
elif [ "$1" = midway ]; then
  # the panel is a screen of its own and nothing moves on it, so it gives two frames and no more: with the other screen off,
  # the desktop puts the moving window on the panel
  sleep 2
  kscreen-doctor output.Virtual-0.disable >> /out/kscreen.log 2>&1 || echo "kscreen-doctor disable exit $?" >> /out/kscreen.log
  sleep 4
  mark_stage filter_fails
  touch /tmp/fail-filter
  sleep 8
elif [ "$1" = gone ]; then
  sleep 5
  mark_stage screen_off
  kscreen-doctor output.Virtual-0.disable >> /out/kscreen.log 2>&1 || echo "kscreen-doctor disable exit $?" >> /out/kscreen.log
  # what the server says and does by itself in 15 s; the client may be told that its session ended
  sleep 15
  mark_stage end
  kill -TERM $server 2>/dev/null || true
  how_ended $server 10 term
  python3 -I /test/verify.py gone
  exit
elif [ "$1" = resize ]; then
  # the screen KRdp streams is turned and turned back, as Display Settings turns it (KRdp has no channel by which the
  # client asks a size): each turn changes the stream's size, and KPipeWire rebuilds its encoder for it
  if [ "${KPIPEWIRE_NVENC_CONVERSION:-}" != processor ]; then
    for i in $(seq 1 50); do sleep 1; alive || break; grep -q 'remaking the encoder' /out/krdp.log && break; done
    mark_stage check_remake
  fi
  sleep 3
  alive || ended
  mark_stage turn
  kscreen-doctor output.Virtual-0.rotation.left >> /out/kscreen.log 2>&1 || echo "kscreen-doctor rotation.left exit $?" >> /out/kscreen.log
  sleep 8
  alive || ended
  mark_stage turn_back
  kscreen-doctor output.Virtual-0.rotation.none >> /out/kscreen.log 2>&1 || echo "kscreen-doctor rotation.none exit $?" >> /out/kscreen.log
  sleep 8
elif [ "$1" = two ]; then
  # Two streams in one server. With the card's conversion each stream's encoder is remade once (about 7 s after its first
  # frame), so the first client's remake comes while the second client's stream runs; with CONVERSION=processor nothing
  # is remade. Then the first client leaves: its stream ends and its encoder is closed while the second stream runs.
  if [ "${KPIPEWIRE_NVENC_CONVERSION:-}" != processor ]; then
    for i in $(seq 1 50); do sleep 1; alive || break; [ "$(grep -c 'remaking the encoder' /out/krdp.log)" -ge 2 ] && break; done
    mark_stage check_remake
  fi
  if [ -n "${LEAVE_AT:-}" ]; then
    # at LEAVE_AT seconds after the server's first accepted frame
    first=$(awk '/^FRAME /{print $2; exit}' /out/krdp.log)
    while alive && [ "$(awk -v f="$first" -v n="$(date +%s.%N)" -v l="$LEAVE_AT" 'BEGIN{print (n-f<l)}')" = 1 ]; do sleep .05; done
  else
    sleep 4
  fi
  alive || ended
  kill -0 "$client_a" 2>/dev/null || { echo "FAIL the first client ended before its end mark"; exit 1; }
  mark_stage end_a
  kill "$client_a"
  if gone_within $server 20; then mark_stage server_gone; fi
elif [ "$1" = term ]; then
  # as its unit is stopped, with the client connected and its stream running
  if [ -n "${TERM_AT:-}" ]; then
    # TERM_AT seconds after the server's first accepted frame, whatever the card's conversion is doing
    first=$(awk '/^FRAME /{print $2; exit}' /out/krdp.log)
    while alive && [ "$(awk -v f="$first" -v n="$(date +%s.%N)" -v l="$TERM_AT" 'BEGIN{print (n-f<l)}')" = 1 ]; do sleep .05; done
  else
    if [ "${KPIPEWIRE_NVENC_CONVERSION:-}" != processor ]; then
      for i in $(seq 1 50); do sleep 1; alive || break; grep -q 'remaking the encoder' /out/krdp.log && break; done
      mark_stage check_remake
    fi
    sleep 4
  fi
  alive || ended
  mark_stage term
  kill -TERM $server
  how_ended $server "${STOP_WAIT:-90}" term
  python3 -I /test/verify.py term
  exit
else
  sleep 58
  alive || ended
  touch /tmp/still
  mark_stage still
  sleep 60
  rm /tmp/still
  mark_stage moving_again
  sleep 6
fi
mark_stage end
alive || ended
kill -INT "$grab"; wait "$grab" || true
if [ "$1" = two ]; then
  # the second client leaves too; the server stays, idle, for 6 s (the card's reading then shows what it keeps open)
  mark_stage end_b
  kill "$client"
  sleep 6
  if ! kill -0 $server 2>/dev/null; then rc=0; wait $server || rc=$?; echo "FAIL the server ended after the second client left: server exited $rc"; exit 1; fi
  mark_stage idle
fi
if [ -z "${GDB:-}" ]; then
  # as its unit is stopped: SIGTERM, then 10 s for the server to end (the exit status is written to term.txt)
  mark_stage term
  kill -TERM $server
  how_ended $server 10 term
fi
python3 -I /test/verify.py "$1"
