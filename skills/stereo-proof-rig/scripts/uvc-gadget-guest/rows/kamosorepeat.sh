#!/bin/bash
# Row 682, continuations 10 and 11 (measurement): Kamoso's rows (kamosocap) once for each camera state named in the run
# folder's kamoso-order (one line of states, for example "never yuyv720 mjpg720 never"; without it KAMOSO_STATES, default
# never, KAMOSO_RUNS times, default 3), one after another in one boot. Each run keeps a log of its own
# (kamoso-STATE-log-N.txt, N the run's place in the boot) and says how often Kamoso toggled its recording action in it: a run
# whose Kamoso toggles it tens of thousands of times until its QML overflows takes no photo and no video, and the count tells
# that run apart from a fault of the camera's route. The run folder's kamoso-gst-debug (a GST_DEBUG value) keeps GStreamer's
# log of each run as kamoso-STATE-gst-N.log.gz.
# Continuation 11: each run's log is its own (before, kamosocap appended every run of a state to one file, so the counts of
# the later runs held the earlier runs' toggles: 2, 4, 6), and each run says where its Kamoso stood in the boot.
. /kit/uvc-gadget-guest/rows/common.sh
order=${KAMOSO_ORDER:-$(cat /results/kamoso-order 2>/dev/null)}
if [ -z "$order" ]; then
	for n in $(seq 1 "${KAMOSO_RUNS:-3}"); do order="$order ${KAMOSO_STATES:-never}"; done
fi
KAMOSO_GST_DEBUG=${KAMOSO_GST_DEBUG:-$(cat /results/kamoso-gst-debug 2>/dev/null)}
export KAMOSO_GST_DEBUG
n=0
for s in $order; do
	n=$((n + 1))
	before=$(find /results -maxdepth 1 -name 'kamoso-*-log-*.txt' | wc -l)
	echo "== run $n, state $s, $(date -u +%T.%3N); runs of this row before it in this boot: $before; the kamoso row ran before: $([ -e /results/kamoso.txt ] && echo yes || echo no)"
	rm -f "/tmp/kamoso-$s.txt" "/tmp/kamoso-gst-$s.log" "/results/kamoso-$s-gst.log.gz"
	KAMOSO_STATES=$s bash "$K/rows/kamosocap.sh"
	cp "/results/kamoso-$s-log.txt" "/results/kamoso-$s-log-$n.txt" 2>/dev/null
	[ -e "/results/kamoso-$s-gst.log.gz" ] && mv "/results/kamoso-$s-gst.log.gz" "/results/kamoso-$s-gst-$n.log.gz"
	t=$(grep -c 'Recording action' "/results/kamoso-$s-log-$n.txt" 2>/dev/null) || true
	o=$(grep -c 'Maximum call stack size exceeded' "/results/kamoso-$s-log-$n.txt" 2>/dev/null) || true
	k=$(grep -c '^== kamoso start' "/results/kamoso-$s-log-$n.txt" 2>/dev/null) || true
	echo "kamosorepeat run $n ($s): Kamoso toggled its recording action ${t:-?} times; ${o:-?} stack overflow lines; Kamoso started ${k:-?} time(s)"
done
