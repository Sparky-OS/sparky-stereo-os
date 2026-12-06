#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# rig-host-clock-memory.sh start|stop ROW_FOLDER IMAGE CLOCK_DIR: the host's second clock of a rig row, with its log on a
# tmpfs of a container (no file of it waits on a disk's journal while the row runs). CLOCK_DIR holds rig-clock; IMAGE is any
# image with a shell and libstdc++; DOCKER_HOST names the daemon; NAME_PREFIX (default rig-) starts the container's name.
# stop copies host-clock.log and the clock's processor ticks into ROW_FOLDER. A stop file left from an earlier row is refused.
set -uo pipefail
act=$1 out=$2 image=$3 clock=$4 name=${NAME_PREFIX:-rig-}hclock-$(basename "$2") dir=$2.hclock
if [ "$act" = start ]; then
  mkdir -p "$dir"; [ -e "$dir/stop" ] && { echo "$dir/stop is left from an earlier row" >&2; exit 2; }
  docker create --name "$name" --pull=never --ulimit core=1 --cpus 1 --network none --user "$(id -u):$(id -g)" \
    --tmpfs /m:rw,size=64m,mode=1777 --mount "type=bind,src=$clock,dst=/b,readonly" --mount "type=bind,src=$dir,dst=/o" "$image" \
    bash -c '/b/rig-clock /m/host-clock.log 10 & p=$!; until [ -e /o/stop ]; do sleep 0.2; done; awk "{print \$14+\$15}" /proc/$p/stat > /o/ticks; kill $p; wait $p; cp /m/host-clock.log /o/host-clock.log' > /dev/null || exit 2
  docker start "$name" > /dev/null
else
  : > "$dir/stop"; docker wait "$name" > /dev/null; docker rm "$name" > /dev/null
  mv "$dir/host-clock.log" "$out/host-clock.log"; echo "host clock cpu ticks $(cat "$dir/ticks") (of $(getconf CLK_TCK) a second), in memory" > "$out/host-clock-cpu"
fi
