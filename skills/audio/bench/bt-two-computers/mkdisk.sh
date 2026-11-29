#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# mkdisk.sh IMAGE OUTDIR HOOKDIR: the rig computers' disk (OUTDIR/root.img) from the rig image IMAGE (mkrig.sh), with
# HOOKDIR the unpacked sparky-stereo-hardware package under test (its usr/share/wireplumber goes into the disk).
# Environment: DOCKER_HOST, CONTAINER_IDS, RIG_KEY (its .pub is the key the computers accept), PREFIX.
set -euo pipefail
IMAGE=${1:?rig image}; OUT=$(mkdir -p "${2:?output folder}" && cd "$2" && pwd); HOOK=$(cd "${3:?unpacked hardware package}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd); KS=$(cd "$HERE/../../../stereo-proof-rig/scripts/kernel-guest" && pwd)
: "${CONTAINER_IDS:?}" "${RIG_KEY:?}"
cp "$RIG_KEY.pub" "$OUT/id_ed25519.pub"; cp "$KS/vm-net.service" "$HERE/notify-standin.py" "$HERE/mkroot-guest.sh" "$OUT/"
NAME=${PREFIX:-kc990}-mkdisk-$$
docker create --name "$NAME" --ulimit core=1 --platform linux/amd64 --cpus 4 --network none -e "KERNEL=$(uname -r)" \
	--mount "type=bind,src=$OUT,dst=/vm" --mount "type=bind,src=/lib/modules/$(uname -r),dst=/hostmods,readonly" \
	--mount "type=bind,src=$HOOK,dst=/hook,readonly" "$IMAGE" bash /vm/mkroot-guest.sh >/dev/null
docker inspect -f '{{.Id}}' "$NAME" >>"$CONTAINER_IDS"
status=0; docker start -a "$NAME" || status=$?
docker rm "$NAME" >/dev/null
[ "$status" = 0 ] || { echo "disk failed ($status)" >&2; exit "$status"; }
ls -ls "$OUT/root.img"
