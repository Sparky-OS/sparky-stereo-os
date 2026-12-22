#!/bin/bash
# Row 888: the root side of the DLNA proof, in the computer's container (--network none, NET_ADMIN and NET_RAW: nothing
# routes out of the container's own network namespace; no Docker network, house rule for discovery tests). Then the
# person's session as uid 1000 (session.sh), which runs the rows (scenario.py).
# Continuation 2: the television is no longer in this namespace. This container joins the PID namespace of the
# television's container (run.sh starts it first, tv.sh) and makes a veth pair whose other end goes into that container's
# network namespace (netns 1, its init): pc0 10.88.0.1 here, tv0 10.88.0.2, .3 and .4 there (tv.sh). So the set's
# SSDP, its HTTP and the stream cross a real link between two namespaces, and a foreign address is a different one.
#   NET=start   pc0 comes up before the session starts
#   NET=later   pc0 stays down (no address) until the scenario drops ctl/net-up: the daemon starts with no network up
#   tcpdump on pc0 (from the moment it is up): every TCP segment and SSDP datagram between the two sides
# ROWS names what the rows run on:
#   green      the builds under test: build2/kpw-install and build2/throw-usr-install (prefix /usr), laid over the image
#   installed  nothing laid over the image: the packages installed in it (the installed-package proof)
#   base       KPipeWire as the image has it (the two-encodes harness); kpw21: build2/kpw-install alone
#   nomark     as green, with KPipeWire built with the mark switched off (build2/kpw-nomark-install): the mark's red
#   any other  a red: build2/kpw-install-ROWS and build2/throw-usr-install-ROWS, any pair of builds named so
# Usage: setup.sh OUT_DIR
set -u
OUT=${1:?out dir}
cat /sys/fs/cgroup/cpu.stat > "$OUT/pc-start.cpu.stat"
trap 'cat /sys/fs/cgroup/cpu.stat > "$OUT/pc-end.cpu.stat"' EXIT
ROWS=${ROWS:?red, green or nomark}
NET=${NET:-start}
mkdir -p "$OUT/ctl"
echo "setup start $(date -u --iso-8601=seconds) rows $ROWS net $NET" > "$OUT/times.txt"
ip link set lo up
ip link add pc0 type veth peer name tv0 netns 1 || { echo "the veth end could not be moved into the television's namespace" >> "$OUT/times.txt"; exit 4; }
ip link add dummy0 type dummy
ip link set dummy0 multicast on
ip addr add 10.81.0.1/24 dev dummy0
net_up() {
    # dummy0 (Avahi's interface) comes up with pc0: with NET=later no interface but lo is up at the daemon's start
    ip link set dummy0 up
    ip addr add 10.88.0.1/24 dev pc0
    ip link set pc0 up
    ip route add 239.0.0.0/8 dev pc0 src 10.88.0.1
    tcpdump -Z root -i pc0 -U -w "$OUT/pc0.pcap" tcp or udp port 1900 > "$OUT/tcpdump-pc0.log" 2>&1 &
    echo $! > "$OUT/tcpdump.pid"
    echo "pc0 up $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$OUT/times.txt"
    {
        ip -brief addr
        ip route
        readlink /proc/self/ns/net
    } > "$OUT/net.txt" 2>&1
}
if [ "$NET" = start ]; then
    net_up
else
    (
        while [ ! -e "$OUT/ctl/net-up" ]; do sleep 0.2; done
        net_up
        wait
    ) &
fi
# row W1: pc0 goes down when the scenario asks (the network a set was found on going down during a Throw)
(
    while [ ! -e "$OUT/ctl/net-down" ]; do sleep 0.2; done
    ip link set pc0 down
    echo "pc0 down $(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" >> "$OUT/times.txt"
) &
# KDNSSD's Avahi backend needs a system bus and avahi-daemon (the Cast route's discovery); Avahi listens on a dummy
# interface only, with nothing announced (the Cast route is not in this round)
sed -i -e 's/^#\?allow-interfaces=.*/allow-interfaces=dummy0/' -e 's/^#\?use-ipv6=.*/use-ipv6=no/' \
    -e 's/^#\?publish-workstation=.*/publish-workstation=no/' /etc/avahi/avahi-daemon.conf
grep -q '^allow-interfaces=dummy0' /etc/avahi/avahi-daemon.conf || sed -i '/^\[server\]/a allow-interfaces=dummy0' /etc/avahi/avahi-daemon.conf
# continuation 3, row C1 (ROWSET cast): one fake Cast device of the package's own loopback rig (tests/fake-cast-device.py),
# announced by Avahi from a static service file read at its start (the image has no avahi-publish), under this host's own
# name, whose address on Avahi's interface is 10.81.0.1, where the device listens (a static hosts-file name resolved to no
# address in the first try)
# ROWSET words: the same device as a model whose table row lists AV1, which no computer here encodes for a Throw
# ROWSET german: that model too, in a session whose language is German
if [ "${ROWSET:-all}" = german ]; then
    localedef -i de_DE -f UTF-8 de_DE.UTF-8 || { echo "de_DE.UTF-8 could not be made" >> "$OUT/times.txt"; exit 6; }
fi
if [ "${ROWSET:-all}" = cast ] || [ "${ROWSET:-all}" = words ] || [ "${ROWSET:-all}" = german ]; then
    MODEL=Chromecast; [ "${ROWSET:-all}" = cast ] || MODEL="Google TV Streamer"
    cat > /etc/avahi/services/cast-fixture.service <<XML
<?xml version="1.0" standalone='no'?>
<!DOCTYPE service-group SYSTEM "avahi-service.dtd">
<service-group>
  <name>Cast fixture</name>
  <service>
    <type>_googlecast._tcp</type>
    <port>8009</port>
    <txt-record>id=5d7a9c4e81ab4c3d9e2f000000000881</txt-record>
    <txt-record>fn=Cast fixture</txt-record>
    <txt-record>md=$MODEL</txt-record>
    <txt-record>ca=4101</txt-record>
    <txt-record>ve=05</txt-record>
    <txt-record>rs=</txt-record>
  </service>
</service-group>
XML
    mkdir -p "$OUT/cast"
    openssl req -x509 -newkey rsa:2048 -nodes -keyout "$OUT/cast/key.pem" -out "$OUT/cast/cert.pem" -days 1 -subj /CN=fake-cast-device > /dev/null 2>&1
    chown -R 1000:1000 "$OUT/cast"
    setpriv --reuid=1000 --regid=1000 --clear-groups python3 -I /recipe/tests/fake-cast-device.py --bind 10.81.0.1 --log "$OUT/cast/device.log" \
        --cert "$OUT/cast/cert.pem" --key "$OUT/cast/key.pem" --out "$OUT/cast" --mode normal --name "Cast fixture" --model "$MODEL" \
        --udn 5d7a9c4e81ab4c3d9e2f000000000881 --capture-seconds 40 --seconds 900 > "$OUT/cast/stdout.log" 2>&1 &
fi
mkdir -p /run/dbus
dbus-daemon --system --fork
avahi-daemon -D
case $ROWS in
green)
    cp -a /build2/kpw-install/. /
    cp -a /build2/throw-usr-install/. /
    ;;
installed | base)
    ;;
kpw21)
    cp -a /build2/kpw-install/. /
    ;;
nomark)
    cp -a /build2/kpw-nomark-install/. /
    cp -a /build2/throw-usr-install/. /
    ;;
*)
    [ -d "/build2/kpw-install-$ROWS" ] && [ -d "/build2/throw-usr-install-$ROWS" ] || { echo "no builds named $ROWS in build2" >> "$OUT/times.txt"; exit 5; }
    cp -a "/build2/kpw-install-$ROWS/." /
    cp -a "/build2/throw-usr-install-$ROWS/." /
    ;;
esac
ldconfig
{
    echo "rows $ROWS"
    dpkg-query -W sparky-stereo-throw libkpipewire6 libkpipewirerecord6 kwin-wayland libkscreen-bin gmediarender libupnp22 \
        libgupnp-1.6-0 libgssdp-1.6-0 libsoup-3.0-0 ffmpeg libavcodec63 libx264-165 libstereo-declare1
    sha256sum /usr/lib/x86_64-linux-gnu/libKPipeWireRecord.so.6.7.4 /usr/lib/x86_64-linux-gnu/libexec/sparky-stereo-throwd /build2/eyes-client
} > "$OUT/installed.txt" 2>&1
mkdir -p "$OUT/home"
getent passwd 1000 > /dev/null || useradd -u 1000 -M -d "$OUT/home" -s /bin/bash person
chown -R 1000:1000 "$OUT/home"
chown 1000:1000 "$OUT"
chmod 755 "$OUT"
setpriv --reuid=1000 --regid=1000 --groups="$(stat -c %g /dev/dri/* 2> /dev/null | sort -u | paste -sd, -)" env HOME="$OUT/home" ROWS="$ROWS" ENCODER="${ENCODER:-libx264}" NET="$NET" ROWSET="${ROWSET:-all}" GDB="${GDB:-}" \
    RIG_COMMIT="${RIG_COMMIT:-}" bash /scripts/dlna-rig/session.sh "$OUT"
RC=$?
echo "session exit $RC $(date -u --iso-8601=seconds)" >> "$OUT/times.txt"
# ctl/done (the television's side ends) is touched by run.sh once this container has exited: the television's container
# holds the PID namespace this one joined, and its end killed this script before it could exit (status 137)
kill $(jobs -p) 2> /dev/null
[ -s "$OUT/tcpdump.pid" ] && kill "$(cat "$OUT/tcpdump.pid")" 2> /dev/null
wait 2> /dev/null
chmod -R a+rX "$OUT"
exit $RC
