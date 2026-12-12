#!/bin/bash
# The real-driver camera rig (row 682), in the guest at each boot, as root:
# 1. the run's shared folders over 9p: kit (this rig's scripts folder), results (read-write), and read only each package set
#    the host shares (stage, held, kamoso61, probe, next, c7, c8, c9, c12, x32, dbg; whichever are there; x32 and dbg are read
#    by a row, never installed by the setup: dbg holds debug-symbol packages a row installs when it runs a program under gdb);
# 2. the run's package set: /results/set.list names set folders, one per line; every .deb of amd64 or all in them whose
#    package the image has installed is installed with dpkg, a later folder's build over an earlier one's;
# 3. the camera: the gadget made and bound to the controller (guest/gadget.sh start), not plugged in yet;
# 4. the person's session (logged in on tty1, an active session on seat0: PipeWire, WirePlumber with its own V4L2 monitor,
#    the Camera page's unit), then the camera plugged in, as a person plugs a camera into a running session;
# 5. the command channel: each /results/cmd/NAME.sh runs once as root, NAME.out and NAME.rc beside it; with NAME.limit (the
#    host's limit in seconds) a row still running then is killed with its process group (rc 124), and the next one runs.
# (no set -u: an empty associative array counts as unset there)
say() { echo "RIG $*"; }
K=/kit/uvc-gadget-guest
say "setup $(date -u +%FT%TZ) kernel $(uname -r)"
modprobe 9pnet_virtio; modprobe 9p
tags() { for f in /sys/bus/virtio/drivers/9pnet_virtio/virtio*/mount_tag; do [ -r "$f" ] && tr -d "\000" <"$f" && echo; done; }
for _ in $(seq 1 300); do tags | grep -qx results && break; sleep 0.1; done
t=$(tags)
mountpoint -q /results || mount -t 9p -o trans=virtio,version=9p2000.L,rw results /results
mountpoint -q /kit || mount -t 9p -o trans=virtio,version=9p2000.L,ro kit /kit
for s in stage held kamoso61 probe next c7 c8 c9 c12 x32 dbg; do
	echo "$t" | grep -qx "$s" || continue
	mkdir -p "/sets/$s"
	mountpoint -q "/sets/$s" || mount -t 9p -o trans=virtio,version=9p2000.L,ro "$s" "/sets/$s"
done
mkdir -p /results/cmd /var/log/rig

declare -A pick
if [ -r /results/set.list ]; then
	while read -r s; do
		[ -n "$s" ] && [ -d "/sets/$s" ] || continue
		for d in "/sets/$s"/*.deb; do
			[ -e "$d" ] || continue
			a=$(dpkg-deb -f "$d" Architecture); p=$(dpkg-deb -f "$d" Package)
			case $a in amd64 | all) ;; *) continue ;; esac
			dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'install ok installed' || continue
			pick[$p]=$d
		done
	done </results/set.list
fi
if [ ${#pick[@]} -gt 0 ]; then
	DEBIAN_FRONTEND=noninteractive dpkg -i "${pick[@]}" >/var/log/rig/set-install.log 2>&1
	say "set $(tr '\n' ' ' </results/set.list): dpkg exit $? for ${#pick[@]} packages"
else
	say "set: the image's own (published)"
fi
# a probe of a change: a SPA plugin library in the probe set replaces the installed one of the same name, and the probe
# set's root/ is laid over the guest's root (a configuration file as a change would ship it)
if grep -qx probe /results/set.list 2>/dev/null; then
	if [ -d /sets/probe/root ]; then
		cp -r --no-preserve=ownership /sets/probe/root/. /
		say "probe files over the root: $(cd /sets/probe/root && find . -type f | tr '\n' ' ')"
	fi
	for so in /sets/probe/libspa-*.so; do
		[ -e "$so" ] || continue
		dest=$(dpkg -L libspa-0.2-modules | grep "/$(basename "$so")$" | head -n1)
		[ -n "$dest" ] && cp "$so" "$dest" && say "probe library $(basename "$so") over $dest: $(sha256sum "$dest" | cut -c1-16)"
	done
fi
dpkg-query -W -f='${Package} ${Version}\n' pipewire libspa-0.2-modules libpipewire-0.3-0t64 wireplumber gstreamer1.0-pipewire \
	libqt6multimedia6 sparky-stereo-camera kamoso >/results/installed.txt
cat /results/installed.txt

bash "$K/guest/gadget.sh" start >/var/log/rig/gadget.log 2>&1
say "gadget start: exit $? ($(tail -n1 /var/log/rig/gadget.log))"
# the person logged in on tty1: an active session on seat0, as at a desktop. WirePlumber's V4L2 monitor starts only while
# the user's seat is active (monitor.camera.seat-monitoring, monitors/v4l2/enumerate-device.lua), so a lingering user's
# seatless session never sees a camera
mkdir -p /etc/systemd/system/getty@tty1.service.d
printf '[Service]\nExecStart=\nExecStart=-/sbin/agetty --autologin person --noclear %%I $TERM\n' >/etc/systemd/system/getty@tty1.service.d/autologin.conf
systemctl daemon-reload
systemctl restart getty@tty1
for _ in $(seq 1 300); do [ -S /run/user/1000/bus ] && break; sleep 0.2; done
. "$K/guest/lib.sh"
for _ in $(seq 1 150); do P wpctl status >/dev/null 2>&1 && break; sleep 0.2; done
sid=$(loginctl list-sessions --no-legend | awk '$3 == "person" && $4 == "seat0" {print $1; exit}')
say "session: ${sid:-none} on seat0, $(loginctl show-session "$sid" -p State -p Class -p Type 2>/dev/null | tr '\n' ' ')$(P systemctl --user is-active pipewire wireplumber sparky-stereo-camera | tr '\n' ' ')"
bash "$K/guest/gadget.sh" plug >>/var/log/rig/gadget.log 2>&1
say "$(tail -n1 /var/log/rig/gadget.log)"
say "READY"

while :; do
	for f in /results/cmd/*.sh; do
		[ -e "$f" ] || continue
		[ -e "${f%.sh}.rc" ] && continue
		lim=$(cat "${f%.sh}.limit" 2>/dev/null)
		if [ -n "$lim" ]; then
			# timeout signals its whole process group, so the programs a row started in the background end with it
			timeout -k 10 "$lim" bash "$f" >"${f%.sh}.out" 2>&1
		else
			bash "$f" >"${f%.sh}.out" 2>&1
		fi
		rc=$?
		[ "$rc" = 124 ] && echo "[killed at the row's limit of $lim s]" >>"${f%.sh}.out"
		echo "$rc" >"${f%.sh}.rc"
	done
	sleep 0.5
done
