#!/bin/bash
# Row 682, continuation 7: Kamoso under gdb in the state never (the camera at MJPG 2592x1944 at 15, decoded and turned to RGBA
# for it by PipeWire's converter), up to three starts of 45 s, for the backtrace of a crash seen there; Kamoso's own debug
# symbols are installed from the set's folders when they are there.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
v=$(dpkg-query -W -f='${Version}' kamoso)
for d in /sets/*/kamoso-dbgsym_"${v}"_amd64.deb; do [ -e "$d" ] && dpkg -i "$d" >/dev/null 2>&1 && break; done
echo "kamoso $v, debug symbols: $(dpkg-query -W -f='${Version}' kamoso-dbgsym 2>/dev/null || echo none)"
P mkdir -p /home/person/Pictures /home/person/Videos
for try in 1 2 3; do
	state never >/dev/null
	P sh -c 'Xvfb :77 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 & echo $! >/tmp/xvfb.pid'
	sleep 1
	P env -u QT_QUICK_BACKEND DISPLAY=:77 QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 timeout 60 gdb -q -batch \
		-ex 'set pagination off' -ex run -ex 'thread apply all bt 12' --args kamoso >/tmp/gdb-$try.txt 2>&1 &
	g=$!
	sleep 45
	kill "$(cat /tmp/xvfb.pid)" 2>/dev/null
	wait "$g" 2>/dev/null
	cp /tmp/gdb-$try.txt /results/kamoso-gdb-$try.txt
	if grep -q 'received signal SIGSEGV' /tmp/gdb-$try.txt; then
		echo "start $try: SIGSEGV"
		sed -n '/received signal SIGSEGV/,/^$/p' /tmp/gdb-$try.txt | head -n 4
		grep -A14 '^Thread .*(Thread.*' /tmp/gdb-$try.txt | grep -B2 -A12 'SIGSEGV\|#0 ' | head -n 40 | cut -c1-200
		break
	else
		echo "start $try: no crash in 45 s"
	fi
	sleep 2
done
