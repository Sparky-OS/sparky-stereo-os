#!/bin/bash
# The camera of the real-driver rig (row 682), in the guest as root: the kernel's UVC gadget on dummy_hcd (the rig's build with
# isochronous transfers, loaded at SuperSpeed), so the guest's own uvcvideo binds a USB camera, and uvc-feeder behind it.
#   gadget.sh start [N]    frames, modules, the gadget in configfs, bound to the controller; not plugged in yet
#   gadget.sh plug | unplug [N]    the feeder started (unit rig-feeder) or stopped: the UVC function connects the device only
#                      while a program holds its setup events, so this is a cable put in or pulled
#   gadget.sh nodes [N]    prints "HOST /dev/videoN" (uvcvideo's capture node) and "GADGET /dev/videoM"
# N is the camera: 0 (the default, plugged in at the session's start) or 1, a second camera on a second controller. The
# second controller exists only when the run asks for two cameras (/results/cameras holds 2, rig.sh's CAMERAS=2): dummy_hcd
# makes its controllers when it is loaded. Camera N has its own gadget (rig, rig1), serial (682, 6821), table, feeder unit
# (rig-feeder, rig-feeder1) and feeder log (feeder.log, feeder1.log); the rows' marks are in camera 0's log.
# The modes, in the driver's order (the descriptors' order), as the user-space rig's video33 had them:
#   YUYV 640x480 (30, 15), 1280x720 (10, 5), 2592x1944 (5, 2); MJPG 640x480 (30), 1280x720 (60, 30), 1920x1080 (30),
#   2592x1944 (15, 10). The first rate of each size is its default. The feeder's log: /var/log/rig/feeder.log.
set -euo pipefail
N=${2:-0}
case $N in 0 | 1) ;; *) echo "camera $N: 0 or 1" >&2; exit 2 ;; esac
SFX=${N#0}
G=/sys/kernel/config/usb_gadget/rig$SFX
F=$G/functions/uvc.0
FR=/var/lib/rig/frames
TABLE=/var/lib/rig/table$SFX
LOG=/var/log/rig
UNIT=rig-feeder$SFX
SERIAL=682$SFX
# bytes per service interval: 1024 bytes x 1 transaction x 16 bursts (SuperSpeed)
MAXPACKET=1024 MAXBURST=15 PAYLOAD=$((1024 * 16))
MODES='YUYV 640 480 333333,666666
YUYV 1280 720 1000000,2000000
YUYV 2592 1944 2000000,5000000
MJPG 640 480 333333
MJPG 1280 720 166666,333333
MJPG 1920 1080 333333
MJPG 2592 1944 666666,1000000'

frames() { # eight pictures per mode (FFmpeg's testsrc2, its frame number drawn in), raw YUYV or whole JPEG files
	mkdir -p "$FR"
	local f w h
	while read -r f w h _; do
		[ -e "$FR/$f-${w}x$h-7.raw" ] && continue
		if [ "$f" = YUYV ]; then
			ffmpeg -nostdin -loglevel error -f lavfi -i "testsrc2=size=${w}x$h:rate=30" -frames:v 8 -pix_fmt yuyv422 \
				-c:v rawvideo -f image2 -start_number 0 "$FR/$f-${w}x$h-%d.raw"
		else
			ffmpeg -nostdin -loglevel error -f lavfi -i "testsrc2=size=${w}x$h:rate=30" -frames:v 8 -pix_fmt yuvj422p \
				-c:v mjpeg -q:v 4 -f image2 -start_number 0 "$FR/$f-${w}x$h-%d.raw"
		fi
	done <<<"$MODES"
}

configure() {
	modprobe libcomposite
	modprobe usb_f_uvc
	# the rig's dummy_hcd (updates/), never the kernel's own: it refuses isochronous endpoints
	local mod
	mod=$(modinfo -n dummy_hcd)
	case $mod in */updates/*) ;; *) echo "dummy_hcd is the kernel's own ($mod), not the rig's build" >&2; exit 1 ;; esac
	# one controller per camera the run asks for, at the first load (a second camera's start finds the module loaded)
	lsmod | grep -q '^dummy_hcd ' || modprobe dummy_hcd is_super_speed=1 num="$(cat /results/cameras 2>/dev/null || echo 1)"
	[ -e "/sys/class/udc/dummy_udc.$N" ] || { echo "no controller dummy_udc.$N: the run asked for $(cat /results/cameras 2>/dev/null || echo 1) camera(s)" >&2; exit 1; }
	mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config
	mkdir -p "$G"
	echo 0x1d6b >"$G/idVendor"   # Linux Foundation
	echo 0x0104 >"$G/idProduct"  # Multifunction Composite Gadget
	echo 0xEF >"$G/bDeviceClass"; echo 0x02 >"$G/bDeviceSubClass"; echo 0x01 >"$G/bDeviceProtocol"
	mkdir -p "$G/strings/0x409"
	echo "Sparky Stereo rig" >"$G/strings/0x409/manufacturer"
	echo "Rig camera modes" >"$G/strings/0x409/product"
	echo "$SERIAL" >"$G/strings/0x409/serialnumber"
	mkdir -p "$G/configs/c.1/strings/0x409"
	echo UVC >"$G/configs/c.1/strings/0x409/configuration"
	echo 500 >"$G/configs/c.1/MaxPower"
	mkdir -p "$F"
	mkdir -p "$F/control/header/h"
	ln -s "$F/control/header/h" "$F/control/class/fs/"
	ln -s "$F/control/header/h" "$F/control/class/ss/"
	# no control: the host asks for none, and the feeder answers none
	echo 0 >"$F/control/processing/default/bmControls"
	echo 0 >"$F/control/terminal/camera/default/bmControls"
	mkdir -p "$F/streaming/uncompressed/yuyv" "$F/streaming/mjpeg/mjpeg"
	local f w h iv d
	while read -r f w h iv; do
		[ "$f" = YUYV ] && d=$F/streaming/uncompressed/yuyv/${w}x$h || d=$F/streaming/mjpeg/mjpeg/${w}x$h
		mkdir -p "$d"
		echo "$w" >"$d/wWidth"; echo "$h" >"$d/wHeight"
		echo $((w * h * 2)) >"$d/dwMaxVideoFrameBufferSize"
		echo "${iv%%,*}" >"$d/dwDefaultFrameInterval"
		tr , '\n' <<<"$iv" >"$d/dwFrameInterval"
	done <<<"$MODES"
	mkdir -p "$F/streaming/header/h"
	ln -s "$F/streaming/uncompressed/yuyv" "$F/streaming/header/h/"
	ln -s "$F/streaming/mjpeg/mjpeg" "$F/streaming/header/h/"
	for s in fs hs ss; do ln -s "$F/streaming/header/h" "$F/streaming/class/$s/"; done
	echo 1 >"$F/streaming_interval"
	echo $MAXPACKET >"$F/streaming_maxpacket"
	echo $MAXBURST >"$F/streaming_maxburst"
	ln -s "$F" "$G/configs/c.1/"
	# the table the feeder answers from, read back from configfs (the indexes exist once the header is linked)
	mkdir -p "$(dirname "$TABLE")"
	{
		echo "INTF $(cat "$F/control/bInterfaceNumber" 2>/dev/null || echo 0) $(cat "$F/streaming/bInterfaceNumber" 2>/dev/null || echo 1)"
		echo "FMT $(cat "$F/streaming/uncompressed/yuyv/bFormatIndex") YUYV"
		echo "FMT $(cat "$F/streaming/mjpeg/mjpeg/bFormatIndex") MJPG"
		while read -r f w h iv; do
			[ "$f" = YUYV ] && d=$F/streaming/uncompressed/yuyv || d=$F/streaming/mjpeg/mjpeg
			echo "FRM $(cat "$d/bFormatIndex") $(cat "$d/${w}x$h/bFrameIndex") $w $h $((w * h * 2)) ${iv%%,*} ${iv//,/ }"
		done <<<"$MODES"
	} >"$TABLE"
}

gadget_node() { local v; for v in /sys/class/udc/dummy_udc.$N/device/gadget*/video4linux/video*; do [ -e "$v" ] && echo "/dev/$(basename "$v")" && return 0; done; return 1; }
host_node() { # uvcvideo's capture node of this camera (index 0; index 1 is its metadata node), told apart by its USB serial
	local v
	for v in /sys/class/video4linux/video*; do
		[ "$(basename "$(readlink -f "$v/device/driver" 2>/dev/null)")" = uvcvideo ] || continue
		[ "$(cat "$(readlink -f "$v/device")/../serial" 2>/dev/null)" = "$SERIAL" ] || continue
		[ "$(cat "$v/index")" = 0 ] && echo "/dev/$(basename "$v")" && return 0
	done
	return 1
}

case ${1:?start, plug, unplug or nodes} in
start)
	mkdir -p "$LOG"
	frames
	[ -d "$F" ] || configure
	cc -O2 -Wall -o /usr/local/bin/uvc-feeder /kit/uvc-gadget-guest/guest/uvc-feeder.c
	cc -O2 -Wall -o /usr/local/bin/v4l2-grab /kit/uvc-gadget-guest/guest/v4l2-grab.c
	# bound to the controller, but the UVC function keeps the device disconnected (bind_deactivated) until a program
	# subscribes to its setup events: the feeder is the cable (plug starts it, unplug stops it)
	[ -n "$(cat "$G/UDC")" ] || echo "dummy_udc.$N" >"$G/UDC"
	# the interfaces are numbered at the bind, not before: the table's INTF line is written now
	sed -i "s/^INTF .*/INTF $(cat "$F/control/bInterfaceNumber") $(cat "$F/streaming/bInterfaceNumber")/" "$TABLE"
	echo "gadget made and bound to $(cat "$G/UDC"), its node $(gadget_node || true), interfaces $(sed -n 's/^INTF //p' "$TABLE"), not plugged in"
	;;
plug)
	node=$(gadget_node || true)
	[ -n "$node" ] || { echo "the gadget has no video node" >&2; exit 1; }
	systemctl is-active -q "$UNIT" && { echo "plugged already: $(host_node || true)"; exit 0; }
	systemd-run --unit="$UNIT" --collect -p StandardOutput=append:$LOG/feeder$SFX.log -p StandardError=append:$LOG/feeder$SFX.log \
		/usr/local/bin/uvc-feeder "$node" "$TABLE" "$FR" "$PAYLOAD"
	for _ in $(seq 1 100); do [ -n "$(host_node || true)" ] && break; sleep 0.1; done
	udevadm settle
	echo "plugged: $(host_node || true)"
	;;
unplug)
	systemctl stop "$UNIT" 2>/dev/null || true
	for _ in $(seq 1 100); do [ -z "$(host_node || true)" ] && break; sleep 0.1; done
	udevadm settle
	echo "unplugged"
	;;
nodes)
	echo "HOST $(host_node || true)"
	echo "GADGET $(gadget_node || true)"
	;;
esac
