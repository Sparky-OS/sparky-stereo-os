#!/bin/bash
# The real-driver camera rig (row 682), after row 681's: run a script (standard input) in the guest as root through the
# command channel; wait up to SECONDS (default 60) for it to end, then print its output and its exit status. The guest
# kills a row still running at SECONDS (exit 124, its process group ended), so one row that hangs does not keep the rows
# after it from running; the host waits 20 s more for that.
# usage: RUN=FOLDER gcmd.sh NAME [SECONDS] < script
C=${RUN:?the run folder}/cmd
n=${1:?name}; t=${2:-60}
mkdir -p "$C"; rm -f "$C/$n.sh" "$C/$n.out" "$C/$n.rc"
echo "$t" >"$C/$n.limit"
cat >"$C/$n.tmp" && mv "$C/$n.tmp" "$C/$n.sh"
for _ in $(seq 1 $(((t + 20) * 2))); do
	[ -e "$C/$n.rc" ] && break
	# a guest whose kernel panicked or stopped answers nothing more: give up at once
	grep -q -a 'Kernel panic' "$RUN/console.log" 2>/dev/null && { echo "[$n: the guest's kernel panicked: $(grep -a -m1 'Kernel panic' "$RUN/console.log" | tr -d '\033' | cut -c1-160)]"; exit 3; }
	sleep 0.5
done
cat "$C/$n.out" 2>/dev/null
echo "[$n: exit $(cat "$C/$n.rc" 2>/dev/null || echo 'still running')]"
