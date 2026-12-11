#!/bin/bash
# Row 682, continuation 8: how long the camera keeps streaming after the last program ends. A program streams 30 buffers
# and ends; the time from its end to the gadget's stream-off (the feeder's "STREAMOFF (host)", which the host's uvcvideo
# causes by setting the streaming interface back to its zero-bandwidth alternate setting) is read on the same clock
# (CLOCK_MONOTONIC), for a program with no caps and a raw-only one, in the camera states never (MJPG 2592x1944 at 15) and
# yuyv720 (YUYV 1280x720 at 10). PASS within one second. On a real camera that is the time its light stays on. The A10's
# camera: 0.2 to 0.3 s on the published set, 5.0 to 5.1 s with the camera made through the adapter (WirePlumber's suspend).
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
mono() { python3 -c 'import time; print("%.1f" % (time.monotonic() * 1000))'; }
for st in never yuyv720; do
	for kind in none raw; do
		state "$st" >/dev/null
		# the node rests after the state's replug before the program starts
		sleep 2
		mark "soff-$st-$kind"
		case $kind in
		none) P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! fakesink >/dev/null 2>&1 ;;
		raw) P timeout 30 gst-launch-1.0 -q pipewiresrc target-object="$CAM" stream-properties="$PWPROPS" num-buffers=30 ! video/x-raw ! fakesink >/dev/null 2>&1 ;;
		esac
		rc=$?
		end=$(mono)
		# wait until the camera stopped as often as it started after the mark (10 s at most)
		waitfor 10 sh -c "w=\$(sed -n '/^FEEDER MARK soff-$st-$kind\$/,\$p' $FEEDLOG); [ \$(echo \"\$w\" | grep -c 'STREAMOFF') -ge 1 ] && [ \$(echo \"\$w\" | grep -c 'STREAMOFF') -ge \$(echo \"\$w\" | grep -c ' STREAMON ') ]" || true
		# the last stream-off after the mark: a node that went idle and running again while the program started stops and
		# starts the camera once more, and its first stream-off then falls inside the program's run (the stream-on count
		# says so)
		off=$(since "soff-$st-$kind" | grep 'STREAMOFF' | tail -n1 | awk '{print $2}')
		on=$(since "soff-$st-$kind" | grep -c ' STREAMON ')
		got=$(committed "soff-$st-$kind")
		if [ -n "$off" ]; then
			ms=$(python3 -c "print(round($off - $end))")
		else
			ms=none
		fi
		[ "$rc" = 0 ] && [ "$on" -ge 1 ] && [ "$ms" != none ] && [ "$ms" -le 1000 ]
		row "streamoff-$st-$kind" $? "the camera stopped streaming $ms ms after the program ended (limit 1000 ms; ${on} stream-on, streamed [$got]; the program ended with $rc)"
	done
done
