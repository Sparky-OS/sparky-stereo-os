#!/bin/bash
# The real-driver camera rig (row 682), in the guest as root: is the camera a real uvcvideo camera, and does it stream each
# kind of mode intact? Prints the kernel's lines, the device, the formats uvcvideo lists, and for three modes a plain V4L2
# capture: the mode, the rate, and each frame compared byte for byte with the pictures the feeder sends.
. /kit/uvc-gadget-guest/guest/lib.sh
echo "== kernel"
uname -r
modinfo -n dummy_hcd
dmesg | grep -iE "dummy|uvc|gadget|video|new .* USB device|USB device number" | tail -n 25
lsusb -v -d 1d6b:0104 2>/dev/null | grep -E "bcdUSB|bInterfaceNumber|bAlternateSetting|bEndpointAddress|Transfer Type|wMaxPacketSize|bMaxBurst|wBytesPerInterval|Mult" | tr -s " " | sort | uniq -c
h=$(hostnode)
echo "== camera node: $h"
d=$(readlink -f "/sys/class/video4linux/$(basename "$h")/device/..")
echo "usb device $(basename "$d"): $(cat "$d/idVendor"):$(cat "$d/idProduct") '$(cat "$d/product")' speed $(cat "$d/speed") Mb/s, driver $(basename "$(readlink -f "/sys/class/video4linux/$(basename "$h")/device/driver")")"
v4l2-ctl -d "$h" --info | sed -n '1,12p'
v4l2-ctl -d "$h" --list-formats-ext
echo "== the camera's mode at plug-in: $(v4l2-ctl -d "$h" --get-fmt-video | grep -E 'Width|Pixel Format' | tr -s ' ' | tr '\n' ' ') $(v4l2-ctl -d "$h" --get-parm | grep 'Frames per second')"
check() { # check FOURCC W H FPS: capture 12 frames, compare each with the feeder's pictures
	local out=/tmp/smoke-$1-$2x$3 ok=0 bad=0 f r
	rm -rf "$out"; mkdir -p "$out"
	mark "smoke-$1-$2x$3-$4"
	v4l2-grab "$h" 12 "$out" "$1" "$2" "$3" "$4" | sed 's/^/   /'
	for f in "$out"/frame-*.raw; do
		r=no
		for k in 0 1 2 3 4 5 6 7; do cmp -s "$f" "/var/lib/rig/frames/$1-$2x$3-$k.raw" && { r=yes; break; }; done
		[ "$r" = yes ] && ok=$((ok + 1)) || bad=$((bad + 1))
	done
	echo "   frames identical to a picture the feeder sent: $ok, not identical: $bad"
	echo "   the feeder: $(since "smoke-$1-$2x$3-$4" | grep -E 'COMMIT|STREAMON' | cut -d' ' -f3- | tr '\n' '|')"
}
check MJPG 2592 1944 15
check YUYV 1280 720 10
check MJPG 1280 720 30
check YUYV 640 480 30
check YUYV 2592 1944 5
