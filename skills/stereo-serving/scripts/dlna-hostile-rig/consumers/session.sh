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
kwin_wayland --virtual --no-lockscreen --output-count 1 --width 1280 --height 720 --socket=w0 >/out/kwin.log 2>&1 &
for i in $(seq 1 100); do test -S "$XDG_RUNTIME_DIR/w0" && break; sleep .1; done
export WAYLAND_DISPLAY=w0 QT_QPA_PLATFORM=wayland
/tmp/surface > /out/surface.log 2>&1 &
sleep 2
function mark_stage() { echo "$(date +%s.%N) $*" |tee -a /out/times; }
if [ "$1" = spectacle ]; then
  mark_stage launch
  # libx264 unless ENCODER names another (h264_nvenc: a recording that opens NVIDIA's encoder, then Spectacle must end)
  LD_PRELOAD=/tmp/trace.so KPIPEWIRE_FORCE_ENCODER=${ENCODER:-libx264} spectacle -b -n -R screen -o /tmp/home/video.mp4 >/out/spectacle.log 2>&1 &
  recorder=$!
  sleep 2
  /fakeinput k:28 >/out/key.log 2>&1
  for i in $(seq 1 70); do grep -q '^FRAME ' /out/spectacle.log && break; sleep .1; done
  grep -q '^FRAME ' /out/spectacle.log || { echo 'FAIL no Spectacle frame'; exit 1; }
  mark_stage first
  sleep 10
  mark_stage finish
  timeout 5 spectacle -b -n -R screen >>/out/stop.log 2>&1 || true
  for i in $(seq 1 120); do kill -0 $recorder 2>/dev/null || break; sleep .1; done
  # Spectacle ends once its recording is written; one still running 12 s after the stop is recorded and then killed
  if kill -0 $recorder 2>/dev/null; then mark_stage recorder_running; kill -KILL $recorder; else mark_stage recorder_ended; fi
  ls -l /tmp/home /tmp/home/Videos || true
  ffprobe -v error -select_streams v -count_frames -show_entries stream=codec_name,duration,width,height,nb_read_frames -of json /tmp/home/video.mp4 > /out/record.json
  ffmpeg -v error -xerror -i /tmp/home/video.mp4 -vf 'fps=4,scale=1:1' -pix_fmt rgb24 -f rawvideo /out/pixels
  python3 -I /test/verify.py spectacle
  exit
fi
enc=libx264
case $1 in remake|noremake|resize|two|keeperfail) enc=h264_nvenc ;; esac
if [ "$1" = noremake ] || [ "$1" = keeperfail ] || [ "${CONVERSION:-}" = processor ]; then export KPIPEWIRE_NVENC_CONVERSION=processor; fi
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
env "${force[@]}" LD_PRELOAD=$preload "${server_cmd[@]}" --certificate /tmp/local.crt --certificate-key /tmp/local.key --plasma --monitor 0 --address 127.0.0.1 --username test --password "$token" >/out/krdp.log 2>&1 &
server=$!
sleep 2
kill -0 $server
DISPLAY=:91 xfreerdp /v:127.0.0.1 /u:test /p:"$token" /cert:tofu /gfx:AVC420 /size:1280x720 /f -clipboard /log-level:WARN > /out/xfreerdp.log 2>&1 &
client=$!
[ "$1" = two ] || unset token
if [ "$1" = keeperfail ] && [ -n "${FAIL_OPEN_EVERY:-}" ]; then
  # the small session refused at every open: with NVENC forced no stream can start, so no frame is awaited; 20 s of what
  # the server says and does, then the server must still run
  mark_stage moving
  sleep 20
  mark_stage end
  if ! kill -0 $server 2>/dev/null; then rc=0; wait $server || rc=$?; echo "FAIL the server ended: server exited $rc"; exit 1; fi
  : > /out/pixels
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
else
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
  sleep 4
  alive || ended
  kill -0 "$client_a" 2>/dev/null || { echo "FAIL the first client ended before its end mark"; exit 1; }
  mark_stage end_a
  kill "$client_a"
  sleep 20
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
  if [ -z "${GDB:-}" ]; then
    # as its unit is stopped: SIGTERM, then 10 s for the server to end (the exit status is written to term.txt)
    mark_stage term
    kill -TERM $server
    for i in $(seq 1 100); do kill -0 $server 2>/dev/null || break; sleep .1; done
    if kill -0 $server 2>/dev/null; then mark_stage term_running; echo running > /out/term.txt; kill -KILL $server
    else rc=0; wait $server || rc=$?; mark_stage term_ended; echo "exit $rc" > /out/term.txt; fi
  fi
fi
python3 -I /test/verify.py "$1"
