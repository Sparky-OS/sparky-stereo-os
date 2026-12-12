#!/bin/sh
# run.sh NAME STEPFILE FIXTURE PROGRAM... (host side): one fresh container, D-Bus session and Stereo KWin per case, as
# the user, no network, no core dumps (--ulimit core=1), with the AMD render node (Stereo KWin's virtual output needs one,
# or every capture is cancelled), bounded by timeout. Environment:
#   IMAGE    the rig image (Debian testing with the edition's packages: kwin-wayland, the program, python3-pil, python3-numpy,
#            python3-gi, fake input built into /opt/rig/bin by ../../../stereo-proof-rig/scripts/build-fakeinput.sh)
#   FIXTURES the folder mkfix.py wrote;  OUT a folder for captures and states;  HOMES a folder for each case's home
#   PROGRAM_DIR (optional) a build folder mounted at /gw, for a program run from its build (env LD_LIBRARY_PATH=/gw/bin /gw/bin/gwenview)
set -eu
here=$(cd "$(dirname "$0")" && pwd)
proof=$(cd "$here/../../../stereo-proof-rig/scripts" && pwd)
name=$1 steps=$2 fixture=$3; shift 3
mkdir -p "$OUT" "$HOMES/$name"
build=""; [ -z "${PROGRAM_DIR:-}" ] || build="--mount type=bind,src=$PROGRAM_DIR,dst=/gw,readonly"
# shellcheck disable=SC2086
timeout "${LIMIT:-240}" docker run --rm --name "correction-save-$name" --pull=never --ulimit core=1 --network none --cap-add SYS_NICE \
	--cpus 4 --user "$(id -u):$(id -g)" --device /dev/dri/renderD128 --group-add "$(stat -c %g /dev/dri/renderD128)" $build \
	-e HOME=/home/u/case -e WAIT -e TD -e LANG=en_US.UTF-8 \
	--mount type=bind,src="$OUT",dst=/out --mount type=bind,src="$HOMES/$name",dst=/home/u/case \
	--mount type=bind,src="$FIXTURES",dst=/fx,readonly --mount type=bind,src="$here",dst=/rig,readonly \
	--mount type=bind,src="$here/steps",dst=/steps,readonly --mount type=bind,src="$proof",dst=/scripts,readonly \
	"$IMAGE" sh -c 'dbus-run-session -- sh /rig/case.sh /out "$@"' sh "$name" "/steps/$steps" "$fixture" "$@"
