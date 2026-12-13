#!/bin/sh
# run.sh NAME STEPFILE FIXTURE PROGRAM... (host side): one fresh container, D-Bus session and Stereo KWin per case, as
# the user, no network, no core dumps (--ulimit core=1), with the AMD render node (Stereo KWin's virtual output needs one,
# or every capture is cancelled), bounded by timeout. Environment:
#   IMAGE    the rig image (Debian testing with the edition's packages: kwin-wayland, the program, python3-pil, python3-numpy,
#            python3-gi, fake input built into /opt/rig/bin by ../../../stereo-proof-rig/scripts/build-fakeinput.sh)
#   FIXTURES the folder mkfix.py wrote;  OUT a folder for captures and states;  HOMES a folder for each case's home
#   PROGRAM_DIR (optional) a build folder mounted at /gw, for a program run from its build (env LD_LIBRARY_PATH=/gw/bin /gw/bin/gwenview)
#   STEPS_DIR (optional) the folder of STEPFILE, ./steps by default (../half-size-views/steps for row 747's rows)
#   RIGBIN (optional) a folder with the proof rig's wlrec.so and refuse-shim.so built in the rig image, for WLREC=1 and REFUSE=1
#   SEED, WLREC, REFUSE, TD, WAIT, W, H, SW are handed to case.sh; each case starts from an empty home
#   CONTAINER_PREFIX (optional) the start of the container names, correction-save by default
set -eu
here=$(cd "$(dirname "$0")" && pwd)
proof=$(cd "$here/../../../stereo-proof-rig/scripts" && pwd)
name=$1 steps=$2 fixture=$3; shift 3
# a choice kept by an earlier run of the same case must not decide this one
rm -rf "${HOMES:?}/$name"
mkdir -p "$OUT" "$HOMES/$name"
build=""; [ -z "${PROGRAM_DIR:-}" ] || build="--mount type=bind,src=$PROGRAM_DIR,dst=/gw,readonly"
[ -z "${RIGBIN:-}" ] || build="$build --mount type=bind,src=$RIGBIN,dst=/rigbin,readonly"
# shellcheck disable=SC2086
timeout "${LIMIT:-240}" docker run --rm --name "${CONTAINER_PREFIX:-correction-save}-$name" --pull=never --ulimit core=1 --network none --cap-add SYS_NICE \
	--cpus 4 --user "$(id -u):$(id -g)" --device /dev/dri/renderD128 --group-add "$(stat -c %g /dev/dri/renderD128)" $build \
	-e HOME=/home/u/case -e WAIT -e TD -e W -e H -e SW -e SEED -e WLREC -e REFUSE -e LANG=en_US.UTF-8 \
	--mount type=bind,src="$OUT",dst=/out --mount type=bind,src="$HOMES/$name",dst=/home/u/case \
	--mount type=bind,src="$FIXTURES",dst=/fx,readonly --mount type=bind,src="$here",dst=/rig,readonly \
	--mount type=bind,src="${STEPS_DIR:-$here/steps}",dst=/steps,readonly --mount type=bind,src="$proof",dst=/scripts,readonly \
	--mount type=bind,src="$here/../half-size-views",dst=/halfsize,readonly \
	"$IMAGE" sh -c 'dbus-run-session -- sh /rig/case.sh /out "$@"' sh "$name" "/steps/$steps" "$fixture" "$@"
