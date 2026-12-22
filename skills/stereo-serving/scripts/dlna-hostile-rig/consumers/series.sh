#!/bin/bash
# SPDX-FileCopyrightText: 2026 Daniel Campos Ramos
# SPDX-License-Identifier: GPL-3.0-or-later
# A series of consumers/run.sh runs, one at a time, each alone on the card for its whole length, or said as had company.
# For each run:
#  - no container of the rig running (names starting RIG_PREFIX, up to 900 s);
#  - the card quiet for QUIET seconds in a row (default 20): no encoder session and no program computing on it but the
#    compositor that draws the person's own desktop (a process whose cgroup names KEEP_UNIT, default
#    plasma-kwin_wayland.service), read every 2 s, up to WAIT seconds (default 600; gate.txt beside the run's evidence);
#  - during the run the card read every second (card-during.csv: time, encoder sessions and use, then each other
#    computing program, tagged "ours" when it runs in one of the rig's containers, else "OTHER");
#  - a run with an OTHER reading is kept as NAME.aN and made again, up to ATTEMPTS (default 3); NAME is then the attempt
#    that was alone, or the last one when none was (attempts.txt says which).
# Needs nvidia-smi on the host; every attempt is bounded by run.sh's own timeouts and by timeout 300 here.
# Usage: RIG_DIR=... [RIG_PREFIX=dlna-rig] series.sh LIST_FILE   (LIST_FILE lines: NAME IMAGE KIND [VAR=VALUE...])
set -u
: "${RIG_DIR:?where the evidence goes}" "${1:?a list file}"
command -v nvidia-smi > /dev/null || { echo "FAIL nvidia-smi is not on this host: the card cannot be read, so no run can be said to be alone" >&2; exit 2; }
R=$(dirname "$(readlink -f "$0")")/run.sh
P=${RIG_PREFIX:-dlna-rig} QUIET=${QUIET:-20} WAIT=${WAIT:-600} ATTEMPTS=${ATTEMPTS:-3} KEEP_UNIT=${KEEP_UNIT:-plasma-kwin_wayland.service}
mkdir -p "$RIG_DIR/consumers"
ours_ids() { docker ps -q --no-trunc --filter "name=$P-" | paste -sd'|'; }
others() {
  local ids; ids=$(ours_ids)
  timeout 20 nvidia-smi --query-compute-apps=pid,process_name,used_memory --format=csv,noheader 2> /dev/null |
  while IFS=, read -r pid name mem; do
    cg=$(cat "/proc/$pid/cgroup" 2> /dev/null)
    case $cg in *"$KEEP_UNIT"*) continue ;; esac
    tag=OTHER; [ -n "$ids" ] && echo "$cg" | grep -Eq "$ids" && tag=ours
    echo "$pid$name$mem $tag"
  done | paste -sd';'; }
sessions() { timeout 20 nvidia-smi --query-gpu=encoder.stats.sessionCount,utilization.encoder --format=csv,noheader,nounits 2> /dev/null | tr -d ' '; }
while read -r NAME IMAGE KIND ENVS; do
  [ -n "$NAME" ] && [ "${NAME#\#}" = "$NAME" ] || continue
  n=0
  while [ $n -lt "$ATTEMPTS" ]; do
    n=$((n + 1))
    OUT=$RIG_DIR/consumers/$NAME
    [ -e "$OUT" ] && mv "$OUT" "$RIG_DIR/consumers/$NAME.a$((n - 1))"
    mkdir -p "$OUT"
    waited=0
    while [ -n "$(docker ps -q --filter "name=$P-")" ] && [ $waited -lt 900 ]; do sleep 2; waited=$((waited + 2)); done
    t=0 quiet=0
    while :; do
      s=$(sessions); o=$(others)
      echo "$(date -u --iso-8601=seconds) sessions,encoder% $s others [$o] load $(cut -d' ' -f1-3 /proc/loadavg)" >> "$OUT/gate.txt"
      if [ "${s%%,*}" = 0 ] && [ -z "$o" ]; then quiet=$((quiet + 2)); else quiet=0; fi
      if [ $quiet -ge "$QUIET" ]; then echo "alone (the card quiet for $quiet s)" >> "$OUT/gate.txt"; break; fi
      if [ $t -ge "$WAIT" ]; then echo "COMPANY after $WAIT s: the run starts with the card shared" >> "$OUT/gate.txt"; break; fi
      sleep 2; t=$((t + 2))
    done
    ( while [ ! -e "$OUT/.stop" ]; do echo "$(date -u +%H:%M:%S.%N | cut -c1-12),$(sessions),[$(others)]"; sleep 1; done ) < /dev/null > "$OUT/card-during.csv" 2>&1 &
    SAMPLER=$!
    echo "== $NAME attempt $n $IMAGE $KIND $ENVS start $(date -u --iso-8601=seconds)"
    rc=0
    # shellcheck disable=SC2086
    env $ENVS IMAGE="$IMAGE" RIG_PREFIX="$P" timeout 300 bash "$R" "$NAME" "$KIND" < /dev/null || rc=$?
    touch "$OUT/.stop"; wait "$SAMPLER"; rm -f "$OUT/.stop"
    company=$(grep -c 'OTHER' "$OUT/card-during.csv")
    echo "== $NAME attempt $n rc $rc end $(date -u --iso-8601=seconds); readings with another program on the card: $company"
    echo "attempt $n: rc $rc, readings with another program on the card $company" >> "$OUT/attempts.txt"
    [ "$company" = 0 ] && break
  done
  for a in "$RIG_DIR/consumers/$NAME".a*; do [ -e "$a/attempts.txt" ] && cat "$a/attempts.txt"; done > "$RIG_DIR/consumers/$NAME/earlier-attempts.txt" 2> /dev/null
done < "$1"
echo "$(date -u --iso-8601=seconds) SERIES DONE"
