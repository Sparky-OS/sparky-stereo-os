#!/bin/bash
# Row 682 on the real driver: the Camera page's close watch. A program opens the camera itself, sets YUYV 640x480 at 30 and
# closes; 3 s later the device should hold the session's mode again (here the best mode, MJPG 2592x1944 at 15: nothing was
# set on the page), never while another program still holds the device. Run on the camera as plugged in at the session's
# start, after a replug and after a second replug (each replug makes a new device node), with another program holding the
# device, then with a second camera (the boot needs CAMERAS=2), each of the two replugged in turn.
. /kit/uvc-gadget-guest/rows/common.sh
BEST="MJPG 2592x1944 15"
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
held_of() { local H=$1; held; }
best_on() { local i; for i in $(seq 1 20); do [ "$(held_of "$1")" = "$BEST" ] && return 0; sleep 1; done; return 1; }
program() { # program NODE TAG: a program opens NODE itself, sets YUYV 640x480 at 30, takes 5 frames and closes
	v4l2-grab "$1" 5 /tmp YUYV 640 480 30 >"/tmp/cw-$2.txt" 2>&1
	sed -n 's/^mode \(.*\) fps,.*/\1/p' "/tmp/cw-$2.txt"
}
check() { # check ROW NODE SET: 3 s after the program closed the device, it holds the session's mode again
	local got
	sleep 3
	got=$(held_of "$2")
	[ "$got" = "$BEST" ]
	row "close-watch-$1" $? "on $2 (inode $(stat -c %i "$2")) a program set [$3] and closed the device; 3 s later it holds [$got]"
}
replug() { # replug CAMERA: unplugged and plugged in again; prints the new node once PipeWire lists it and the unit set its mode
	local n=$1 node
	bash "$K/guest/gadget.sh" unplug "$n" >/dev/null
	bash "$K/guest/gadget.sh" plug "$n" >/dev/null
	node=$(hostnode "$n")
	waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"api.v4l2.path\": \"$node\"')\" ]"
	best_on "$node" || echo "camera $n on $node: the unit did not set the session's mode after the plug-in: [$(held_of "$node")]" >&2
	echo "$node"
}

best_on "$H"
echo "camera $CAM on $H, inode $(stat -c %i "$H"), holds [$(held)]"
check first-plug "$H" "$(program "$H" first)"
H=$(replug 0)
check replugged "$H" "$(program "$H" replugged)"
H=$(replug 0)
check replugged-twice "$H" "$(program "$H" replugged-twice)"

# another program holds the device (as the person, so the unit can see it): no restore until it lets go
rm -f /tmp/holder.ready /tmp/holder.stop
P python3 -c "
import os, time
fd = os.open('$H', os.O_RDWR)
open('/tmp/holder.ready', 'w').close()
while not os.path.exists('/tmp/holder.stop'):
    time.sleep(0.1)
os.close(fd)" &
holder=$!
waitfor 10 test -e /tmp/holder.ready
set_by=$(program "$H" held)
sleep 3
got=$(held_of "$H")
[ "$got" != "$BEST" ]
row close-watch-held-by-another $? "another program holds $H; a program set [$set_by] and closed; 3 s later the device holds [$got] (never put back while a holder remains)"
touch /tmp/holder.stop
wait "$holder"
sleep 3
got=$(held_of "$H")
[ "$got" = "$BEST" ]
row close-watch-holder-left $? "the holder closed $H; 3 s later the device holds [$got]"

# a second camera on the second controller, then each of the two replugged
if [ "$(cat /results/cameras 2>/dev/null)" = 2 ]; then
	bash "$K/guest/gadget.sh" start 1 >>/var/log/rig/gadget.log 2>&1 && bash "$K/guest/gadget.sh" plug 1 >>/var/log/rig/gadget.log 2>&1
	H1=$(hostnode 1)
	waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"api.v4l2.path\": \"$H1\"')\" ]"
	best_on "$H1"
	row close-watch-second-camera $? "a second camera on $H1 (inode $(stat -c %i "$H1")) holds [$(held_of "$H1")] after its plug-in; the first on $H"
	check two-cameras-second "$H1" "$(program "$H1" two-second)"
	H=$(replug 0)
	check two-cameras-first-replugged "$H" "$(program "$H" two-first-replugged)"
	check two-cameras-second-untouched "$H1" "$(program "$H1" two-second-untouched)"
	H1=$(replug 1)
	check two-cameras-second-replugged "$H1" "$(program "$H1" two-second-replugged)"
	check two-cameras-first-untouched "$H" "$(program "$H" two-first-untouched)"
else
	gap close-watch-two-cameras "the boot has one controller (CAMERAS=2 gives a second)"
fi
journalctl --no-pager -o cat _UID=1000 | grep -iE 'sparky-stereo-camera|released|set again|close' | tail -n 16
