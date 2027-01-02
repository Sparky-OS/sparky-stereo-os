#!/bin/bash
# SPDX-FileCopyrightText: 2027 Daniel Campos Ramos
# SPDX-License-Identifier: GPL-3.0-or-later
# kscreen-doctor against a service (kscreen_service.py beside this file) whose answer holds the keys each row names.
# Usage, in a throwaway container: dbus-run-session -- bash kscreen-service-rows.sh OUT red|green [six]
#   red: the build before the brightness read and the ending; green: after both; six: the reader knows all six capability keys.
# The client reads the service, never its own process: KSCREEN_BACKEND_INPROCESS=0 on Qt's offscreen platform.
here=$(cd "$(dirname "$0")" && pwd)
out=$1; expect=$2; mkdir -p $out; export HOME=$out/home XDG_RUNTIME_DIR=/tmp/r NO_AT_BRIDGE=1 LANG=C.UTF-8; mkdir -p -m700 $HOME $XDG_RUNTIME_DIR
export QT_QPA_PLATFORM=offscreen KSCREEN_BACKEND_INPROCESS=0
dpkg-query -W libkscreen-bin libkf6screen8; date -u; fails=0
DOCTOR=${DOCTOR:-kscreen-doctor}
rows=0
row(){ # NAME WANT-EXIT WANT-STDOUT(yes|no) OPTION KEYS...
  rows=$((rows+1))
  n=$1 we=$2 wo=$3 opt=$4; shift 4; rm -f /tmp/ready
  python3 "$here/kscreen_service.py" --ready /tmp/ready "$@" 2>$out/$n.service & p=$!
  for i in $(seq 100); do [ -e /tmp/ready ] && break; sleep .1; done; [ -e /tmp/ready ] || { echo "$n: the stand-in did not start"; cat $out/$n.service; fails=$((fails+1)); return; }
  t0=$(date +%s%N); timeout -k 2 10 $DOCTOR $opt > $out/$n.out 2> $out/$n.err; r=$?; ms=$((($(date +%s%N)-t0)/1000000))
  kill $p; wait $p 2>/dev/null
  have=no; [ -s $out/$n.out ] && have=yes
  v=PASS; [ $r = $we ] && [ $have = $wo ] || { v=FAIL; fails=$((fails+1)); }
  echo "$v $n: kscreen-doctor $opt, keys [$*]: exit $r (want $we) after ${ms} ms, stdout $(wc -c < $out/$n.out) bytes (want $wo); stderr: $(grep -v '^$' $out/$n.err | head -4 | tr '\n' '|')"
}
if [ $expect = green ]; then bad=1; else bad=124; fi
row control-o 0 yes -o
row control-j 0 yes -j
if [ $expect = green ]; then
row brightness-o 0 yes -o brightness=0.35
row brightness-j 0 yes -j brightness=0.35
else
row brightness-o 124 no -o brightness=0.35
row brightness-j 124 no -j brightness=0.35
fi
row unknown-o $bad no -o nobodyKnowsThisKey=1
row unknown-j $bad no -j nobodyKnowsThisKey=1
if [ "$3" = six ]; then w=0 o=yes; else w=$bad o=no; fi
for k in autoRotatePolicy=1 ddcCiAllowed=true edrPolicy=1 iccProfilePath='""' maxBpc=10; do row ${k%%=*}-o $w $o -o $k; done
row drm-screen-o $w $o -o brightness=0.35 iccProfilePath='""' ddcCiAllowed=true maxBpc=0 edrPolicy=1
[ $rows = 12 ] || fails=$((fails+1)); echo "RESULT: $([ $fails = 0 ] && echo passed || echo "FAILED, $fails"), $rows rows run of 12, expected state: $expect $3; details in $out"; [ $fails = 0 ]
