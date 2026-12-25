#!/bin/bash
# fork-tests.sh IMAGE SRC OUT [MODULES...]: the fork's tests (python3 -m unittest) in a container of IMAGE with no network:
# SRC is the fork's tree (copied in, used first on the path) or "installed" for the package the image has; OUT gets
# unittest.txt and exit.txt. FORK_TESTS: the fork's tests/ folder (default: src/variety/tests beside the outputs). The container is named PREFIX-tests-PID, its ID appended to CONTAINER_IDS, then removed.
set -uo pipefail
IMAGE=$1 SRC=$2 OUT=$3; shift 3
: "${CONTAINER_IDS:?}" "${PREFIX:?}"
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
name=${PREFIX}tests-$$
tests=$(cd "${FORK_TESTS:-$(dirname "$0")/../src/variety/tests}" && pwd)
mounts=(--mount "type=bind,src=$tests,dst=/fork-tests,readonly" --mount "type=bind,src=$OUT,dst=/out")
[ "$SRC" = installed ] || mounts+=(--mount "type=bind,src=$SRC,dst=/fork,readonly")
docker create --name "$name" --pull=never --ulimit core=1 --cpus 4 --network none "${mounts[@]}" "$IMAGE" bash -c '
set -o pipefail
mkdir -p /run/t && cp -r /fork-tests /run/t/tests && cd /run/t
if [ -d /fork ]; then cp -r /fork/variety /fork/variety_lib /run/t/; [ ! -d /fork/po ] || cp -r /fork/po /run/t/; fi
export PYTHONPATH=/run/t:/usr/lib/python3/dist-packages HOME=/run/t/home
mkdir -p "$HOME"
python3 -m unittest -v '"$*"' > /out/unittest.txt 2>&1; echo $? > /out/exit.txt' > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
docker rm "$name" > /dev/null
cat "$OUT/exit.txt"
