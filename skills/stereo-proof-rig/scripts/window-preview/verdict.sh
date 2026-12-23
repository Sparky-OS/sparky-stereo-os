#!/bin/bash
# SPDX-License-Identifier: MIT
# verdict.sh OUTDIR: a row's own verdict, printed and added to OUTDIR/run.log: the session ended with status 0, plasmashell
# and KWin still ran at its end, and plasmashell's log has no crash line. A status of 0 alone says none of the last three,
# and a row that started nothing (an image that is gone) fails here by its missing log. What a row shows is judged apart.
D=${1:?the row}; v=PASS; w=
grep -q 'END .* rc=0$' "$D/run.log" 2> /dev/null || { v=FAIL; w="$w the session's status is not 0;"; }
grep -q 'plasmashell still running at the end' "$D/session.log" 2> /dev/null || { v=FAIL; w="$w plasmashell did not run to the end;"; }
grep -q 'kwin still running at the end' "$D/session.log" 2> /dev/null || { v=FAIL; w="$w KWin did not run to the end;"; }
n=$(grep -ci 'KCrash\|crashed\|Segmentation fault\|ThreadSanitizer: \(data race\|heap\)' "$D/plasmashell.log" 2> /dev/null)
[ "${n:-0}" = 0 ] || { v=FAIL; w="$w $n crash lines in plasmashell.log;"; }
echo "SESSION VERDICT $v:${w:- plasmashell and KWin running at the end, no crash line in plasmashell.log}" | tee -a "$D/run.log"
[ $v = PASS ]
