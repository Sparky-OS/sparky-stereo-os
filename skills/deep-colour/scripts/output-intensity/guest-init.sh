#!/bin/busybox sh
# The guest init of rows 688 and 687: the published kernel's modules, one VKMS device made through configfs with a connector per EDID
# named on the kernel line (edids=a,b,...), the KWin root over 9p (read only) and the row script in a chroot.
/bin/busybox mkdir -p /proc /sys /dev /run /tmp /sbin /usr/bin /usr/sbin
/bin/busybox --install -s /bin
export PATH=/bin:/sbin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
mount -t tmpfs tmpfs /run
mount -t tmpfs tmpfs /tmp
exec 0</dev/console 1>/dev/console 2>&1
for m in $(cat /modules.order); do a=; [ $m = vkms ] && a=create_default_dev=0; insmod /lib/modules/$m.ko $a 2>/dev/null || grep -q "^$m " /proc/modules || echo "R|insmod|$m|failed"; done
mount -t configfs configfs /sys/kernel/config 2>/dev/null
mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null
row=none edids=valid types=
for a in $(cat /proc/cmdline); do case $a in row=*) row=${a#row=} ;; edids=*) edids=${a#edids=} ;; types=*) types=${a#types=} ;; esac; done
echo "R|row|$row|edids|$edids|types|$types|product|$(cat /sys/class/dmi/id/product_name 2>/dev/null)"
mkdir -p /out /r
mount -t 9p -o trans=virtio,version=9p2000.L out /out || echo "R|mount|out|failed"
mount -t 9p -o trans=virtio,version=9p2000.L,ro,cache=loose root /r || echo "R|mount|root|failed"
d=/sys/kernel/config/vkms/rig
mkdir $d
i=0
for e in $(echo $edids | tr , ' '); do
    mkdir $d/planes/primary$i $d/planes/cursor$i $d/crtcs/crtc$i $d/encoders/encoder$i $d/connectors/hdmi$i
    echo 1 > $d/planes/primary$i/type
    echo 2 > $d/planes/cursor$i/type
    ln -s $d/crtcs/crtc$i $d/planes/primary$i/possible_crtcs/crtc$i
    ln -s $d/crtcs/crtc$i $d/planes/cursor$i/possible_crtcs/crtc$i
    ln -s $d/crtcs/crtc$i $d/encoders/encoder$i/possible_crtcs/crtc$i
    # types=14,11,...: the DRM connector type of each EDID's connector (14 eDP, a built-in panel; 11 HDMI-A, the default)
    ty=$(echo "$types," | cut -d, -f$((i + 1)))
    echo ${ty:-11} > $d/connectors/hdmi$i/type
    cat /edid/$e.bin > $d/connectors/hdmi$i/edid
    echo 1 > $d/connectors/hdmi$i/edid_enabled
    ln -s $d/encoders/encoder$i $d/connectors/hdmi$i/possible_encoders/encoder$i
    i=$((i + 1))
done
echo 1 > $d/enabled || echo "R|vkms|enable failed"
for c in /sys/class/drm/card*-*; do echo "R|connector|${c##*/}|$(cat $c/status)|modes $(wc -l < $c/modes)"; done
mount -t proc proc /r/proc
mount -t sysfs sysfs /r/sys
mount -t devtmpfs devtmpfs /r/dev
mkdir -p /r/dev/pts /r/dev/shm
# devtmpfs has no /dev/fd, /dev/stdin, /dev/stdout or /dev/stderr (systemd makes them at boot); bash's process
# substitution needs /dev/fd
ln -s /proc/self/fd /r/dev/fd; ln -s /proc/self/fd/0 /r/dev/stdin; ln -s /proc/self/fd/1 /r/dev/stdout; ln -s /proc/self/fd/2 /r/dev/stderr
mount -t devpts devpts /r/dev/pts
mount -t tmpfs tmpfs /r/dev/shm
for t in /r/tmp /r/run /r/root /r/var/tmp /r/var/lib/dbus /r/etc/xdg/sparky-stereo-hardware; do mount -t tmpfs tmpfs $t 2>/dev/null; done
mkdir -p /r/tmp/out /r/tmp/rig
mount --bind /out /r/tmp/out
cp /rows/* /edid/*.bin /bin/drm-grab /r/tmp/rig/
cp /r/tmp/rig/*.icc /r/tmp/rig/*.json /r/tmp/ 2>/dev/null
chroot /r /bin/sh /tmp/rig/row.sh "$row" "$(cat /proc/cmdline)"
echo "R|exit|$row|$?"
sync
umount /r/tmp/out 2>/dev/null
umount /out 2>/dev/null
poweroff -f
