#!/bin/bash
# mkroot-guest.sh: inside the rig image (mkrig.sh) as root, with /vm the output folder (holding id_ed25519.pub and this
# folder's files), /hostmods the host kernel's /lib/modules/KERNEL read only and /hook the WirePlumber files of
# sparky-stereo-hardware (usr/share/wireplumber/... from the package under test, published or candidate):
# the system of one rig computer, written to /vm/root.img (ext4, sparse) for boot-guest.sh. Both computers boot overlays of
# one base; each gets its own name, chassis and machine id at its first start (setup-guest.sh).
# Adapted from skills/stereo-proof-rig/scripts/kernel-guest/mkroot.sh.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
K=${KERNEL:?host kernel release}
id rig >/dev/null 2>&1 || useradd -m -u 1001 -s /bin/bash -G audio,bluetooth rig
mkdir -p /root/.ssh /home/rig/.ssh
cp /vm/id_ed25519.pub /root/.ssh/authorized_keys; cp /vm/id_ed25519.pub /home/rig/.ssh/authorized_keys
chmod 700 /root/.ssh /home/rig/.ssh; chmod 600 /root/.ssh/authorized_keys /home/rig/.ssh/authorized_keys
printf 'PermitRootLogin prohibit-password\nPasswordAuthentication no\nUseDNS no\n' >/etc/ssh/sshd_config.d/vm.conf
cp /vm/vm-net.service /etc/systemd/system/vm-net.service
# The controller: hci_uart's H:4 line discipline on the second serial port, joined to btvirt (boot-guest.sh). A virtio
# console port is not the hvc tty a line discipline needs (it shows as vport0p0), so the HCI reset never left the guest.
cat >/etc/systemd/system/rig-bt-h4.service <<'EOF'
[Unit]
Description=rig Bluetooth controller (btvirt over ttyS1, H:4)
Before=bluetooth.service
StartLimitIntervalSec=120
StartLimitBurst=6
[Service]
ExecStartPre=/sbin/modprobe -a hci_uart rfcomm bnep
ExecStart=/usr/bin/btattach -B /dev/ttyS1 -P h4
# The emulated UART sometimes loses the controller's init (the kernel logs "unexpected event for opcode ..." and then
# "Opcode 0x0c0d failed: -110", and the management index stays empty): wait for hci0 there, else attach again.
ExecStartPost=/bin/sh -c 'for i in $$(seq 1 20); do btmgmt info 2>/dev/null | grep -q "^hci0:" && exit 0; sleep 1; done; echo "hci0 not in the management index, attaching again"; exit 1'
Restart=on-failure
RestartSec=3
[Install]
WantedBy=multi-user.target
EOF
# Every HCI packet of the computer, from boot on, for the rows (btmon -r reads it).
cat >/etc/systemd/system/rig-btmon.service <<'EOF'
[Unit]
Description=rig HCI trace
Before=rig-bt-h4.service
[Service]
ExecStartPre=/bin/mkdir -p /var/log/rig
ExecStart=/usr/bin/btmon -w /var/log/rig/hci.snoop
[Install]
WantedBy=multi-user.target
EOF
# Each computer's identity from the kernel command line (boot-guest.sh's RIG_APPEND): rig.name= names it, and
# rig.chassis= gives BlueZ's hostname plugin the chassis that makes the class of device a computer (laptop or desktop).
cat >/etc/systemd/system/rig-identity.service <<'EOF'
[Unit]
Description=rig computer identity (chassis for the Bluetooth class)
DefaultDependencies=no
Before=bluetooth.service systemd-hostnamed.service
After=local-fs.target
[Service]
Type=oneshot
ExecStart=/bin/sh -c 'n=$(tr " " "\\n" </proc/cmdline | sed -n "s/^rig.name=//p"); [ -n "$n" ] && { echo "$n" >/etc/hostname; hostname "$n"; }; c=$(tr " " "\\n" </proc/cmdline | sed -n "s/^rig.chassis=//p"); [ -n "$c" ] && printf "CHASSIS=%%s\\n" "$c" >/etc/machine-info || true'
[Install]
WantedBy=sysinit.target
EOF
systemctl enable rig-identity.service >/dev/null 2>&1
mkdir -p /etc/systemd/system/bluetooth.service.d
printf '[Service]\nExecStart=\nExecStart=/usr/libexec/bluetooth/bluetoothd -d\n' >/etc/systemd/system/bluetooth.service.d/rig-debug.conf
# The rig has no seat: WirePlumber's Bluetooth monitor would wait for one (skill audio, bluetooth-voice-dongles.md).
mkdir -p /etc/wireplumber/wireplumber.conf.d
printf 'wireplumber.profiles = {\n  main = {\n    monitor.bluez.seat-monitoring = disabled\n    support.logind = disabled\n  }\n}\n' >/etc/wireplumber/wireplumber.conf.d/90-rig-no-seat.conf
# sparky-stereo-hardware's WirePlumber hook, as the package under test installs it.
cp -a /hook/usr/share/wireplumber/. /usr/share/wireplumber/
# The person's session: started at boot (lingering), with the notification stand-in, kded6 (bluedevil's agent) and kdeconnectd.
mkdir -p /var/lib/systemd/linger; touch /var/lib/systemd/linger/rig
U=/home/rig/.config/systemd/user; mkdir -p $U/default.target.wants /home/rig/rig
install -m 755 /vm/notify-standin.py /usr/local/bin/notify-standin
printf '{"answers": []}\n' >/home/rig/rig/notify-policy.json
ENVS='Environment=QT_QPA_PLATFORM=offscreen XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 "QT_LOGGING_RULES=kdeconnect.*=true;bluedevil.*=true;qt.bluetooth*.debug=true"'
cat >$U/rig-notify.service <<EOF
[Unit]
Description=rig notification stand-in
[Service]
Type=dbus
BusName=org.freedesktop.Notifications
ExecStart=/usr/local/bin/notify-standin /home/rig/rig/notify.log /home/rig/rig/notify-policy.json
[Install]
WantedBy=default.target
EOF
cat >$U/rig-kded.service <<EOF
[Unit]
Description=rig kded6 (bluedevil's agent)
After=rig-notify.service
[Service]
$ENVS
ExecStart=/usr/bin/kded6
[Install]
WantedBy=default.target
EOF
KDECONNECTD=$(dpkg -L kdeconnect | awk '/\/kdeconnectd$/ && !seen { print; seen = 1 }')
cat >$U/rig-kdeconnectd.service <<EOF
[Unit]
Description=rig kdeconnectd
After=rig-notify.service rig-kded.service
[Service]
$ENVS
ExecStart=$KDECONNECTD
[Install]
WantedBy=default.target
EOF
for s in rig-notify rig-kded rig-kdeconnectd; do ln -sf ../$s.service $U/default.target.wants/$s.service; done
chown -R rig:rig /home/rig
systemctl enable vm-net.service ssh.service rig-bt-h4.service rig-btmon.service >/dev/null 2>&1
printf '/dev/vda / ext4 rw 0 1\n' >/etc/fstab
mkdir -p /lib/modules; cp -a /hostmods/. "/lib/modules/$K"
systemctl mask systemd-firstboot.service getty@tty1.service >/dev/null 2>&1 || true
: >/etc/machine-id
passwd -d root >/dev/null
R=/vm/rootfs; rm -rf $R; mkdir -p $R
tar -C / --one-file-system --exclude=./vm --exclude=./hostmods --exclude=./hook --exclude=./proc --exclude=./sys --exclude=./dev --exclude=./run/host-ca.crt --exclude=./run/https-only-apt.sh -cf - . | tar -C $R -xpf -
mkdir -p $R/proc $R/sys $R/dev $R/run $R/tmp
rm -f $R/etc/hostname   # the build container's id (a bind mount there); rig.name= on the kernel line names each computer
printf '127.0.0.1 localhost\n::1 localhost ip6-localhost ip6-loopback\n' >$R/etc/hosts
rm -f /vm/root.img; mke2fs -q -t ext4 -d $R -L rig990 /vm/root.img 8G
rm -rf $R
chown 1000:1000 /vm/root.img
echo image-done
