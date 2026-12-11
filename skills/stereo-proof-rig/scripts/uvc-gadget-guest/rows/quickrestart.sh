#!/bin/bash
# Row 682, continuation 9: a program that starts within the five seconds after another ended (WirePlumber suspends an idle
# node after five seconds; this one starts one second after the first program's end). The first program streams 30
# buffers and ends: one that asks for no mode, or one that names its own (YUY2 640x480 at 30). One second later a second
# program with no caps streams 30 buffers. PASS when the second program's camera streamed the session's mode (the feeder's
# last COMMIT after its mark), the camera started once for it (one STREAMON after its mark), and the camera stopped within
# one second after it ended, as often as it started.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
mono() { python3 -c 'import time; print("%.1f" % (time.monotonic() * 1000))'; }
for st in $STATES; do
	for first in none own; do
		state "$st"
		sleep 2
		k="qr-$st-$first"
		mark "$k-1"
		case $first in
		none) P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! fakesink >/dev/null 2>&1 ;;
		own) P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! video/x-raw,format=YUY2,width=640,height=480,framerate=30/1 ! fakesink >/dev/null 2>&1 ;;
		esac
		rc1=$?
		first_got=$(committed "$k-1")
		sleep 1
		mark "$k-2"
		P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! fakesink >/dev/null 2>&1
		rc2=$?
		end=$(mono)
		waitfor 10 sh -c "w=\$(sed -n '/^FEEDER MARK $k-2\$/,\$p' $FEEDLOG); [ \$(echo \"\$w\" | grep -c 'STREAMOFF') -ge 1 ] && [ \$(echo \"\$w\" | grep -c 'STREAMOFF') -ge \$(echo \"\$w\" | grep -c ' STREAMON ') ]" || true
		on=$(since "$k-2" | grep -c ' STREAMON ')
		offs=$(since "$k-2" | grep -c 'STREAMOFF')
		off=$(since "$k-2" | grep 'STREAMOFF' | tail -n1 | awk '{print $2}')
		got=$(committed "$k-2")
		want=$(want_of "$st")
		if [ -n "$off" ]; then ms=$(python3 -c "print(round($off - $end))"); else ms=none; fi
		[ "$rc1" = 0 ] && [ "$rc2" = 0 ] && [ "$on" = 1 ] && [ "$offs" -ge "$on" ] && [ "$got" = "$want" ] && [ "$ms" != none ] && [ "$ms" -le 1000 ]
		row "quickrestart-$st-$first" $? "the second program streamed [$got], the session's mode [$want]; ${on} stream-on and ${offs} stream-off for it, the last $ms ms after it ended (limit 1000 ms); the first program streamed [$first_got] (ended with $rc1, the second with $rc2)"
	done
done
