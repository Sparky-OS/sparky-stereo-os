#!/bin/bash
# The WebGPU rig (row 820): a built browser package on top of the published-set image, installed by apt from the folder
# that holds it (read only), with no network; apt's plan and log are kept. Usage: make-package-layer.sh
# Env: DOCKER_HOST, DEBS_DIR (the folder with sparky-stereo-browser_*_amd64.deb, e.g. a stage), LOG_DIR (apt's plan and
# log; container-ids), BASE_IMAGE (default webgpu-rig:pub), IMAGE (default webgpu-rig:new), PREFIX (default webgpu-).
set -euo pipefail
: "${DOCKER_HOST:?your Docker socket}" "${DEBS_DIR:?the folder with the built package}" "${LOG_DIR:?where the logs go}"
BASE_IMAGE=${BASE_IMAGE:-webgpu-rig:pub}
IMAGE=${IMAGE:-webgpu-rig:new}
NAME=${PREFIX:-webgpu-}package-layer
mkdir -p "$LOG_DIR"
status=0
docker run --name "$NAME" --pull=never --ulimit core=1 --cpus 4 --platform linux/amd64 --network none --user 0:0 \
    -v "$DEBS_DIR":/debs:ro -v "$LOG_DIR":/logs "$BASE_IMAGE" bash -c '
set -euo pipefail
trap "chown -R 1000:1000 /logs" EXIT
deb=$(ls /debs/sparky-stereo-browser_*_amd64.deb)
apt-get -s install --no-install-recommends "$deb" > /logs/package-layer-apt-plan.txt 2>&1
DEBIAN_FRONTEND=noninteractive apt-get -y --no-install-recommends install "$deb" > /logs/package-layer-apt.txt 2>&1
dpkg-query -W -f "\${Package}\t\${Version}\n" sparky-stereo-browser > /logs/package-layer-installed.txt
' || status=$?
docker inspect -f '{{.Id}}' "$NAME" >> "$LOG_DIR/container-ids"
echo "container exit status: $status"
[ "$status" = 0 ] && docker commit --change 'USER 1000:1000' "$NAME" "$IMAGE"
docker rm "$NAME" > /dev/null
exit "$status"
