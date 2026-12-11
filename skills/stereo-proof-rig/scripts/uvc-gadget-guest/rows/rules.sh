#!/bin/bash
# Row 682 on the real driver: (1) what uvcvideo does to the rate when a program sets a format and no rate; (2) the Camera page's
# release rule (a program's own mode through PipeWire is replaced by the session's once the node is suspended again) and its
# control (no program, nothing set); (3) the close watch on a real character device (a program that opened the camera itself
# leaves its mode; the unit puts the session's back once nobody holds the device, never while someone does).
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"

echo "== a format without a rate (the device held by this shell, so the unit's close watch waits)"
state never
exec 3<"$H"
mark ivr
v4l2-ctl -d "$H" --set-fmt-video=width=1280,height=720,pixelformat=MJPG --set-parm=30 >/dev/null
a=$(held)
mark ivr2
v4l2-ctl -d "$H" --set-fmt-video=width=1280,height=720,pixelformat=MJPG >/dev/null
b=$(held)
exec 3<&-
asked=$(since ivr2 | grep 'PROBE SET_CUR' | head -n1 | sed 's/.*asked //')
[ "$a" = "MJPG 1280x720 30" ] && [ "$b" = "MJPG 1280x720 60" ]
row format-without-rate $? "rate set: [$a]; the same format set again without a rate: [$b] (the frame's first interval is 60); uvcvideo's probe for it: [$asked]"

echo "== the release rule"
state never
mark rel
t0=$(date +%s.%N)
P timeout 20 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=40 ! video/x-raw,format=YUY2,width=640,height=480,framerate=30/1 ! fakesink >/tmp/rel.txt 2>&1
t1=$(date +%s.%N)
waitfor 30 suspended
t2=$(date +%s.%N)
sleep 4
got=$(held)
own=$(committed rel)
after=$(since rel | sed -n '/STREAMOFF/,$p' | grep -c 'PROBE SET_CUR')
[ "$own" = "YUYV 640x480 30" ] && [ "$got" = "MJPG 2592x1944 15" ]
row released $? "the program streamed [$own]; the node was suspended $(python3 -c "print('%.1f' % ($t2 - $t1))") s after the program ended; then the device holds [$got]; probes after the stream ended: $after"
mark quiet
sleep 10
n=$(probes quiet)
[ "$n" = 0 ]; row released-control-no-program $? "probes in 10 s with no program: $n"

echo "== the close watch"
state never
mark cw
v4l2-grab "$H" 5 /tmp YUYV 640 480 30 >/tmp/cw.txt 2>&1
sleep 3
got=$(held)
[ "$got" = "MJPG 2592x1944 15" ]; row close-watch $? "a program opened the camera itself and set [$(committed cw)]; 3 s after it closed the device holds [$got]"
state never
# the holder runs as the person, as a program of the desktop does: the unit (the person's) reads /proc/PID/fd only of the
# person's own processes, so a holder of another account (root here, until continuation 6) is invisible to it
P sleep 15 <"$H" &
holder=$!
sleep 0.5
mark cwh
v4l2-grab "$H" 5 /tmp YUYV 640 480 30 >/tmp/cwh.txt 2>&1
sleep 3
during=$(held)
wait "$holder"
sleep 3
after=$(held)
[ "$during" = "YUYV 640x480 30" ] && [ "$after" = "MJPG 2592x1944 15" ]
row close-watch-another-holder $? "while another process holds the device: [$during]; once it let go: [$after]"
