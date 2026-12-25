#!/bin/bash
# guest-row.sh ROOT NAME "KERNEL ARGS": one boot of the guest (KVM, 4 CPUs, no display, no network), bounded by
# timeout; prints the UTC start and end and the row's R| lines. Adapted from the first-colour-profile guest's own guest-row.sh.
G=${GUEST_DIR:?the guest folder: prep/vmlinuz, initramfs.cpio.gz, the roots and out/}
root=$1 name=$2 args=$3
[ -e "$G/out/rows/$name" ] && { echo "$name: a row of this name was run already"; exit 2; }
mkdir -p "$G/out/rows/$name"
start=$(date -u +%FT%TZ)
timeout ${GUEST_TIMEOUT:-420} qemu-system-x86_64 -name "${GUEST_PREFIX:-rig}-guest-$name" -machine q35 -accel kvm -cpu host -smp 4 -m 4096 \
    -vga none -display none -monitor none -serial stdio -no-reboot -nic none \
    -kernel "$G/prep/vmlinuz" -initrd "$G/initramfs.cpio.gz" \
    -virtfs "local,path=$G/$root,mount_tag=root,security_model=none,readonly=on,id=root" \
    -virtfs "local,path=$G/out,mount_tag=out,security_model=none,id=out" \
    -append "console=ttyS0 panic=-1 loglevel=4 row=$name $args" > "$G/out/rows/$name/console.log" 2>&1
rc=$?
echo "$name root=$root start=$start end=$(date -u +%FT%TZ) qemu=$rc"
grep -a '^R|' "$G/out/rows/$name/console.log" | tr -d '\r'
