#!/bin/bash
# Row 888, continuation 2: the television's side, in a network namespace of its own (the container PREFIX-NAME-tv,
# --network none, started first with --init so its PID namespace can be joined). The session's container joins that PID
# namespace and moves one end of its veth pair here (ip link ... netns 1: PID 1 is this container's init); this script
# then gives the end the set's addresses and starts the sets:
#   10.88.0.2  the set's own address: gmediarender (GStreamer's playbin behind libupnp, uid 1001, sinks fakesink) and
#              the fake and hostile renderers of fixture.py (uid 1001)
#   10.88.0.3  a third address: fixture.py's listener there records every request it gets
#   10.88.0.4  another address on the set's network: goodbyes and announcements forged from it
# Commands from the scenario come as files in OUT/ctl: tv-stop-gone and tv-cont-gone stop and continue the process of
# the "gone" set; done (written by the session's setup.sh) ends this side.
# Usage: tv.sh OUT_DIR
set -u
OUT=${1:?out dir}
cat /sys/fs/cgroup/cpu.stat > "$OUT/tv-start.cpu.stat"
trap 'cat /sys/fs/cgroup/cpu.stat > "$OUT/tv-end.cpu.stat"' EXIT
mkdir -p "$OUT/ctl" "$OUT/tv" "$OUT/fixture" "$OUT/renderer"
chmod 1777 "$OUT/ctl"
echo "tv start $(date -u --iso-8601=seconds)" > "$OUT/tv/times.txt"
for i in $(seq 1 900); do ip link show tv0 > /dev/null 2>&1 && break; sleep 0.1; done
if ! ip link show tv0 > /dev/null 2>&1; then
    echo "no tv0 came in 90 s $(date -u --iso-8601=seconds)" >> "$OUT/tv/times.txt"
    exit 3
fi
ip link set lo up
# libupnp (gmediarender's -I) keeps the LAST IPv4 address getifaddrs lists for the interface (upnpapi.c, UpnpGetIfInfo),
# and the kernel lists a subnet's primary address first, then its secondaries in the order they were added; so the
# third and fourth addresses go first and the set's own address last, and the subnet's route names it as the source
# (the kernel would otherwise pick the primary, .3, for the set's connections and answers). Found in the rig: gmediarender
# described itself on .4 while its stream connection came from the primary, and the daemon refused both, rightly.
ip addr add 10.88.0.3/24 dev tv0
ip addr add 10.88.0.4/24 dev tv0
ip addr add 10.88.0.2/24 dev tv0
ip link set tv0 up
ip route replace 10.88.0.0/24 dev tv0 proto kernel scope link src 10.88.0.2
ip route add 239.0.0.0/8 dev tv0 src 10.88.0.2
echo "tv0 up $(date -u --iso-8601=seconds)" >> "$OUT/tv/times.txt"
{
    ip -brief addr
    ip route
    readlink /proc/self/ns/net
} > "$OUT/tv/net.txt" 2>&1
getent passwd 1001 > /dev/null || useradd -u 1001 -M -d /nonexistent -s /usr/sbin/nologin renderer
chown 1001:1001 "$OUT/renderer" "$OUT/fixture"
setpriv --reuid=1001 --regid=1001 --clear-groups env HOME="$OUT/renderer" GST_DEBUG=2 \
    gmediarender -I tv0 -u 8f0a1c2e-0888-4d1a-9e2f-00000000a888 -f "Software TV" \
    --gstout-videosink fakesink --gstout-audiosink fakesink --logfile stdout > "$OUT/renderer/gmediarender.log" 2>&1 &
GMR=$!
setpriv --reuid=1001 --regid=1001 --clear-groups python3 -I /scripts/dlna-rig/fixture.py "$OUT" > "$OUT/fixture/main.log" 2>&1 &
setpriv --reuid=1001 --regid=1001 --clear-groups python3 -I /scripts/dlna-rig/fixture.py "$OUT" --only gone --port 49210 > "$OUT/fixture/gone.log" 2>&1 &
GONE=$!
echo "gmediarender, fixture main and fixture gone (pid $GONE) started $(date -u --iso-8601=seconds)" >> "$OUT/tv/times.txt"
while [ ! -e "$OUT/ctl/done" ]; do
    for f in "$OUT"/ctl/tv-*; do
        [ -e "$f" ] || continue
        case $(basename "$f") in
        tv-stop-gone*) kill -STOP $GONE && echo "stopped the gone set (SIGSTOP $GONE) $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$OUT/tv/times.txt" ;;
        tv-cont-gone*) kill -CONT $GONE && echo "continued the gone set $(date -u --iso-8601=seconds)" >> "$OUT/tv/times.txt" ;;
        # continuation 3, row B3: gmediarender stopped, so a goodbye from its address is a true one
        tv-stop-gmr*) kill -STOP $GMR && echo "stopped gmediarender (SIGSTOP $GMR) $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$OUT/tv/times.txt" ;;
        tv-cont-gmr*) kill -CONT $GMR && echo "continued gmediarender $(date -u --iso-8601=seconds)" >> "$OUT/tv/times.txt" ;;
        esac
        mv "$f" "$OUT/tv/handled-$(basename "$f")"
    done
    sleep 0.2
done
kill -CONT $GONE 2> /dev/null
kill -CONT $GMR 2> /dev/null
kill $(jobs -p) 2> /dev/null
wait 2> /dev/null
echo "tv end $(date -u --iso-8601=seconds)" >> "$OUT/tv/times.txt"
chmod -R a+rX "$OUT/tv" "$OUT/fixture" "$OUT/renderer" 2> /dev/null
exit 0
