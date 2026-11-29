#!/bin/bash
# Created by Daniel Ramos (Capitain Jack) 2026/11/18
# Copyright 2026 under the GNU GPL3 License
# boot.sh DISK PORT: the guest of mkroot.sh on the HOST'S OWN KERNEL and initrd (the edition's, with its modules in the image), KVM, user networking with ssh on 127.0.0.1:PORT,
# the serial console as a socket (VMDIR/ser-PORT.sock) and a log (VMDIR/serial-PORT.log), the monitor at VMDIR/mon-PORT.sock. DISK is a qcow2 overlay (never the base).
# No -nographic: nothing here touches the host's display, input or devices. VMDIR defaults to this folder; KERNEL to the running kernel's.
D=${1:?disk overlay}; P=${2:-2222}; V=${VMDIR:-$(cd "$(dirname "$0")" && pwd)}; K=${KERNEL:-$(uname -r)}
case "${QEMU_ACCEL:-kvm}" in
 kvm) accel=(-enable-kvm -cpu host); video=virtio-gpu-pci; network=user; kernel_options='systemd.show_status=0 quiet' ;;
 tcg) accel=(-accel tcg -cpu max -nodefaults); video=virtio-vga,id=guestgpu; network=user,restrict=on; kernel_options='systemd.show_status=1 noresume quiet' ;;
 *) echo 'QEMU_ACCEL must be kvm or tcg' >&2; exit 2 ;;
esac
control=()
if [[ ${QEMU_ISOLATED_RUN:-0} == 1 ]]; then
 video=virtio-vga,id=guestgpu
 network=user,restrict=on
 kernel_options='systemd.show_status=1 noresume quiet'
 control=(-nodefaults -qmp "unix:$V/qmp-$P.sock,server=on,wait=off"
          -device qemu-xhci,id=input -device usb-tablet,bus=input.0)
fi
exec qemu-system-x86_64 "${accel[@]}" -smp "${SMP:-4}" -m "${MEM:-6144}" -kernel /boot/vmlinuz-"$K" -initrd /boot/initrd.img-"$K" \
 -append "root=/dev/vda rw console=ttyS0 net.ifnames=0 $kernel_options" -drive "file=$D,if=virtio,format=qcow2" \
 -nic "$network,hostfwd=tcp:127.0.0.1:$P-:22" -device "$video" -display none -chardev "socket,id=s0,path=$V/ser-$P.sock,server=on,wait=off,logfile=$V/serial-$P.log" -serial chardev:s0 \
 -monitor "unix:$V/mon-$P.sock,server,nowait" -pidfile "$V/pid-$P" "${control[@]}"
