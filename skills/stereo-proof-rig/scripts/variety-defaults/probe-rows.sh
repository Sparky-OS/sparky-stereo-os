#!/bin/bash
# probe-rows.sh IMAGE OUT: the rows that need no session, on IMAGE's installed Variety, in containers with no network and
# no graphics card: folders.py (MODE stereo and image: what the rotation takes from the wallpaper places by desktop type),
# meta.py (metadata written into the picture) and pns-order.py (Variety's per-eye path on make-pairs.py's JPS and PNS).
# Each in OUT/NAME with its exit code. Containers PREFIX-probe-NAME-PID, IDs appended to CONTAINER_IDS, then removed.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); IMG=$1; OUT=$(mkdir -p "$2" && cd "$2" && pwd)
: "${CONTAINER_IDS:?}" "${PREFIX:?}"
one() { local n=$1; shift; local name=${PREFIX}probe-$n-$$; mkdir -p "$OUT/$n"
	docker create --name "$name" --pull=never --ulimit core=1 --network none --cpus 4 --user 1000:1000 -e HOME=/tmp/h \
		--mount "type=bind,src=$HERE,dst=/lane,readonly" --mount "type=bind,src=$OUT/$n,dst=/out" "$IMG" \
		timeout 300 bash -c "mkdir -p /tmp/h; $*" > /dev/null
	docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
	local rc=0; docker start -a "$name" > "$OUT/$n/output.txt" 2>&1 || rc=$?
	docker rm -f "$name" > /dev/null 2>&1
	echo "$rc" > "$OUT/$n/exit.txt"; echo "$n exit $rc"
}
one folders-stereo 'python3 /lane/folders.py /out stereo'
one folders-image 'python3 /lane/folders.py /out image'
one meta 'python3 /lane/meta.py /out'
one pns-order 'python3 /lane/make-pairs.py /tmp/pairs 1920 1080 > /out/pairs.txt && cd /tmp && python3 /lane/pns-order.py /tmp/pairs /out && dpkg-query -W variety'
