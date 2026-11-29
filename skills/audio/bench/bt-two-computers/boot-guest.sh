#!/bin/bash
# boot-guest.sh DISK PORT AIR_SOCKET: one computer of the two-computer Bluetooth rig, on the HOST'S OWN KERNEL and initrd
# (kernel-guest's boot.sh, skill stereo-proof-rig), with two changes:
# - its Bluetooth controller is a btvirt server device: the guest's second serial port (ttyS1) is joined to AIR_SOCKET
#   (h4-relay.py in front of btvirt -s's bt-server-bredr, start-air.sh), and the guest attaches it with btattach as an H:4 controller; every guest joined to the
#   same btvirt process can inquire, page and pair with the others, and no Bluetooth radio or host driver is involved;
# - user networking with restrict=on: the guest reaches nothing but the forwarded ssh port on 127.0.0.1, so KDE Connect's
#   LAN discovery (UDP broadcasts on 1716, mDNS) can never leave the guest and meet a real KDE Connect.
# VMDIR holds the sockets and logs; MEM and SMP size the guest. DISK is a qcow2 overlay, never the base.
set -euo pipefail
D=${1:?disk overlay}; P=${2:?ssh port}; AIR=${3:?the relay socket of this computer (start-air.sh)}
V=${VMDIR:?folder for sockets and logs}; K=${KERNEL:-$(uname -r)}
[ -S "$AIR" ] || { echo "no btvirt socket at $AIR" >&2; exit 2; }
# a UNIX socket's path is at most 107 bytes: QEMU refuses a longer one at start and writes no pid file
for s in "$V/ser-$P.sock" "$V/mon-$P.sock"; do
	[ "$(printf %s "$s" | wc -c)" -le 107 ] || { echo "socket path $s is $(printf %s "$s" | wc -c) bytes, at most 107: give the run folder a shorter path" >&2; exit 2; }
done
exec qemu-system-x86_64 -enable-kvm -cpu host -smp "${SMP:-2}" -m "${MEM:-3072}" -kernel "/boot/vmlinuz-$K" -initrd "/boot/initrd.img-$K" \
 -append "root=/dev/vda rw console=ttyS0 net.ifnames=0 systemd.show_status=0 quiet ${RIG_APPEND:-}" -drive "file=$D,if=virtio,format=qcow2" \
 -nic "user,restrict=on,hostfwd=tcp:127.0.0.1:$P-:22" -display none \
 -chardev "socket,id=s0,path=$V/ser-$P.sock,server=on,wait=off,logfile=$V/serial-$P.log" -serial chardev:s0 \
 -chardev "socket,id=bt,path=$AIR" -serial chardev:bt \
 -monitor "unix:$V/mon-$P.sock,server,nowait" -pidfile "$V/pid-$P"
