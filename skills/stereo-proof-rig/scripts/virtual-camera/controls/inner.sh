#!/bin/bash
# Root part inside the proof container: build the rig's shim and probes, install the package under test with apt (its dependencies
# are already in the image, so nothing is downloaded), make the /dev entries Qt lists, then hand over to rows.sh as uid 1000.
set -euo pipefail
MODE=$1
shift
: "${RUN:?}"
export DEBIAN_FRONTEND=noninteractive
mkdir -p "$RUN/vcam" "$RUN/probes" "$RUN/home"
# the session bus answers only a user it can name: a passwd entry for uid 1000
getent passwd 1000 >/dev/null || echo "rig:x:1000:1000:rig:$RUN/home:/bin/bash" >>/etc/passwd
getent group 1000 >/dev/null || echo "rig:x:1000:" >>/etc/group
cc -shared -fPIC -O1 -o "$RUN/vcam/vcam-shim.so" /rig/vcam-shim.c -ldl
cp /rig/vcam/*.cfg "$RUN/vcam/"
chown -R 1000:1000 "$RUN"
as_user() {
	setpriv --reuid=1000 --regid=1000 --clear-groups env HOME="$RUN/home" RUN="$RUN" \
		${PROBE_SPA_LIB:+PROBE_SPA_DIR=$RUN/spa-0.2} ${PROBE_PW_LIB:+PROBE_PW_LIBDIR=$RUN/pwlib} ${QT_PRELOAD:+QT_PRELOAD=$QT_PRELOAD} ${ASK_KINDS:+ASK_KINDS="$ASK_KINDS"} "$@"
}
as_user sh -c "cmake -S /rig/probes -B '$RUN/probes' -G Ninja >'$RUN/probes/cmake.log' 2>&1 && ninja -C '$RUN/probes' >'$RUN/probes/ninja.log' 2>&1" || { tail -n 20 "$RUN/probes/cmake.log"; tail -n 30 "$RUN/probes/ninja.log"; exit 1; }
install_deb() {
	echo "== apt-get install $1"
	apt-get -y --no-install-recommends install "$1" 2>&1 | grep -E '^(Inst|Remv|Setting up|Unpacking|E:)' || true
	echo "installed: sparky-stereo-camera $(dpkg-query -W -f='${Version}' sparky-stereo-camera)"
	dpkg --verify sparky-stereo-camera && echo "dpkg --verify: clean"
}
# a broken link is what Qt lists; VCAM_LINK_TARGET=char makes /dev/videoN a character device of the video4linux major (81),
# as programs that stat() the path or resolve its name expect (GStreamer's v4l2src, v4l2-ctl); the shim answers open() before
# the kernel in every case, and the container's device rules refuse the node to anything the shim does not catch
for n in 30 31 32 33 34 35 36; do
	if [ "${VCAM_LINK_TARGET:-}" = char ]; then mknod "/dev/video$n" c 81 "$n"; chmod 0666 "/dev/video$n"
	# file: a regular file the shim opens for real beside its own descriptor, so inotify sees programs open and close it
	elif [ "${VCAM_LINK_TARGET:-}" = file ]; then : >"/dev/video$n"; chmod 0666 "/dev/video$n"; else ln -sf "${VCAM_LINK_TARGET:-/nonexistent-camera-$n}" "/dev/video$n"; fi
done
# row 682's routes: PROBE_SPA_LIB is a libspa-v4l2.so under test, put in a plugin folder beside the installed plugins
if [ -n "${PROBE_SPA_LIB:-}" ]; then
	mkdir -p "$RUN/spa-0.2/v4l2"
	for d in /usr/lib/x86_64-linux-gnu/spa-0.2/*; do [ "$(basename "$d")" = v4l2 ] || ln -s "$d" "$RUN/spa-0.2/"; done
	cp "$PROBE_SPA_LIB" "$RUN/spa-0.2/v4l2/libspa-v4l2.so"
	chown -R 1000:1000 "$RUN/spa-0.2"
fi
# PROBE_PW_LIB is a libpipewire-0.3.so.0 under test, put in a folder of its own for the daemon's LD_LIBRARY_PATH
if [ -n "${PROBE_PW_LIB:-}" ]; then
	mkdir -p "$RUN/pwlib"
	cp "$PROBE_PW_LIB" "$RUN/pwlib/libpipewire-0.3.so.0"
	chown -R 1000:1000 "$RUN/pwlib"
fi
case $MODE in
red | upgrade) install_deb /deb012/sparky-stereo-camera_0.1.2+lc1_amd64.deb ;;
green) install_deb "$(ls /deb013/sparky-stereo-camera_0.1.3+lc1_amd64.deb)" ;;
prev) install_deb "$(ls /debprev/sparky-stereo-camera_0.1.3+lc1_amd64.deb)" ;;
*) echo "installed (the image's own): sparky-stereo-camera $(dpkg-query -W -f='${Version}' sparky-stereo-camera)" ;;
esac
if [ "$MODE" = upgrade ]; then
	as_user bash /rig/rows.sh before-upgrade
	install_deb "$(ls /deb013/sparky-stereo-camera_0.1.3+lc1_amd64.deb)"
	as_user bash /rig/rows.sh after-upgrade
else
	as_user bash /rig/rows.sh "$MODE" "$@"
fi
as_user bash /rig/rows.sh stop
