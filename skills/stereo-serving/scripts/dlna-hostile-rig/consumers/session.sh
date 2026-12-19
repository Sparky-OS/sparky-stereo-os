#!/bin/bash
# The person's session in the container: PipeWire, WirePlumber, KWin's virtual backend at 1280x720, a full-screen picture
# that turns red and blue every 300 ms until /tmp/still exists, then the program under test (run.sh says which). Every frame
# an encoder accepts is printed by trace.so ("FRAME <time> <codec> <width> <height>"). CONVERSION=processor (from run.sh)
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
  LD_PRELOAD=/tmp/trace.so KPIPEWIRE_FORCE_ENCODER=libx264 spectacle -b -n -R screen -o /tmp/home/video.mp4 >/out/spectacle.log 2>&1 &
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
  ls -l /tmp/home /tmp/home/Videos || true
  ffprobe -v error -select_streams v -count_frames -show_entries stream=codec_name,duration,width,height,nb_read_frames -of json /tmp/home/video.mp4 > /out/record.json
  ffmpeg -v error -xerror -i /tmp/home/video.mp4 -vf 'fps=4,scale=1:1' -pix_fmt rgb24 -f rawvideo /out/pixels
  python3 -I /test/verify.py spectacle
  exit
fi
enc=libx264
case $1 in remake|noremake|resize) enc=h264_nvenc ;; esac
if [ "$1" = noremake ] || [ "${CONVERSION:-}" = processor ]; then export KPIPEWIRE_NVENC_CONVERSION=processor; fi
Xvfb :91 -screen 0 1280x720x24 -nolisten tcp >/out/xvfb.log 2>&1 &
token=$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')
openssl req -x509 -newkey rsa:2048 -nodes -subj /CN=localhost -addext subjectAltName=IP:127.0.0.1 -days 1 -keyout /tmp/local.key -out /tmp/local.crt >/dev/null 2>&1
mark_stage server
server_cmd=(krdpserver)
if [ -n "${GDB:-}" ]; then
  # the fault is caught in the container and its backtrace written to krdp.log; nothing reaches the host's crash handler
  server_cmd=(gdb -batch -nx -ex 'set pagination off' -ex 'handle SIGPIPE nostop noprint pass' -ex "set environment KPIPEWIRE_FORCE_ENCODER $enc"
    -ex 'set environment LD_PRELOAD /tmp/trace.so' -ex run -ex 'info threads' -ex 'thread apply all bt 30' -ex 'bt full 12' -ex 'x/8i $pc-16'
    -ex 'info sharedlibrary' --args krdpserver)
fi
KPIPEWIRE_FORCE_ENCODER=$enc LD_PRELOAD=/tmp/trace.so "${server_cmd[@]}" --certificate /tmp/local.crt --certificate-key /tmp/local.key --plasma --monitor 0 --address 127.0.0.1 --username test --password "$token" >/out/krdp.log 2>&1 &
server=$!
sleep 2
kill -0 $server
DISPLAY=:91 xfreerdp /v:127.0.0.1 /u:test /p:"$token" /cert:tofu /gfx:AVC420 /size:1280x720 /f -clipboard /log-level:WARN > /out/xfreerdp.log 2>&1 &
client=$!
unset token
for i in $(seq 1 160); do grep -q '^FRAME ' /out/krdp.log && break; kill -0 $client && kill -0 $server || break; sleep .1; done
grep -q '^FRAME ' /out/krdp.log || { echo 'FAIL no KRdp frame'; exit 1; }
sleep 2
mark_stage moving
ffmpeg -v error -f x11grab -framerate 5 -video_size 80x80 -i :91+300,200 -vf scale=1:1 -pix_fmt rgb24 -f rawvideo /out/pixels > /out/grab.log 2>&1 &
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
elif [ "$1" = noremake ]; then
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
python3 -I /test/verify.py "$1"
