#!/bin/bash
# proxy.sh SUFFIX...: the allow-list proxy (allowproxy.py) in a container on the default bridge and on an internal
# network made for the rows, their only way out: the named hosts (each suffix and its subdomains) on port 443, nothing
# else, no private address. Environment: DOCKER_HOST, LANE, IMAGE (any image with Python 3), NET, PREFIX.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
LANE=${LANE:?}; IMAGE=${IMAGE:?}; NET=${NET:?}; PREFIX=${PREFIX:-webcad}
docker network inspect "$NET" > /dev/null 2>&1 || docker network create --internal "$NET" > /dev/null
mkdir -p "$LANE/evidence"
docker create --pull=never --name "$PREFIX-proxy" --ulimit core=1 --cpus 1 --user "$(id -u):$(id -g)" \
	--mount "type=bind,src=$HERE,dst=/webcad,readonly" --mount "type=bind,src=$LANE/evidence,dst=/ev" \
	"$IMAGE" python3 -I /webcad/allowproxy.py 3128 /ev/proxy.jsonl "$@" > /dev/null
docker inspect -f '{{.Id}}' "$PREFIX-proxy" >> "$LANE/.container-ids"
docker network connect "$NET" "$PREFIX-proxy"
docker start "$PREFIX-proxy" > /dev/null
echo "proxy $PREFIX-proxy on $NET for: $*"
