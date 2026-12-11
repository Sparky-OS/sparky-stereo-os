#!/bin/bash
# The real-driver camera rig (row 682), after row 681's: run a script (standard input) in the guest as root through the
# command channel; wait up to SECONDS (default 60) for it to end, then print its output and its exit status.
# usage: RUN=FOLDER gcmd.sh NAME [SECONDS] < script
C=${RUN:?the run folder}/cmd
n=${1:?name}; t=${2:-60}
mkdir -p "$C"; rm -f "$C/$n.sh" "$C/$n.out" "$C/$n.rc"
cat >"$C/$n.tmp" && mv "$C/$n.tmp" "$C/$n.sh"
for _ in $(seq 1 $((t * 2))); do [ -e "$C/$n.rc" ] && break; sleep 0.5; done
cat "$C/$n.out" 2>/dev/null
echo "[$n: exit $(cat "$C/$n.rc" 2>/dev/null || echo 'still running')]"
