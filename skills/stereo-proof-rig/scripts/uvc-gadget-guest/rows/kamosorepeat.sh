#!/bin/bash
# Row 682, continuation 10 (measurement): Kamoso's rows in one camera state (KAMOSO_STATES, default never) KAMOSO_RUNS times
# (default 3) in one boot, each run's own log kept (kamoso-STATE-log-N.txt) and how often Kamoso toggled its recording action
# in it: a run whose Kamoso toggles it tens of thousands of times until its QML overflows takes no photo and no video, and
# the count tells that run apart from a fault of the camera's route.
. /kit/uvc-gadget-guest/rows/common.sh
s=${KAMOSO_STATES:-never}
for n in $(seq 1 "${KAMOSO_RUNS:-3}"); do
	echo "== run $n of state $s"
	KAMOSO_STATES=$s bash "$K/rows/kamosocap.sh"
	cp "/results/kamoso-$s-log.txt" "/results/kamoso-$s-log-$n.txt" 2>/dev/null
	echo "kamosorepeat run $n: Kamoso toggled its recording action $(grep -c 'Recording action' "/results/kamoso-$s-log-$n.txt" 2>/dev/null || echo '?') times"
done
