#!/bin/bash
# The WebGPU rig's image (row 820): Debian testing by digest, a published edition tree read only, deb-multimedia, the
# pin files of the published sparky-stereo-apt; the browser, Stereo KWin, Mesa's Vulkan drivers and the capture tools.
# Kept with docker commit, never built from a context. Usage: make-image.sh
# Env: DOCKER_HOST (your socket), REPO (the published tree: its real path, not a symlink), APTX (the published
# sparky-stereo-apt unpacked with dpkg-deb -x), WORK (an empty scratch folder for the logs), HTTPS_APT (the build
# repository's tools/https-only-apt.sh), IMAGE (default webgpu-rig:pub), BASE (default: the digest below), LOG_DIR
# (container-ids; default WORK).
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd -P)
: "${DOCKER_HOST:?your Docker socket}" "${REPO:?the published tree}" "${APTX:?sparky-stereo-apt unpacked}" "${WORK:?a scratch folder}" "${HTTPS_APT:?tools/https-only-apt.sh of the build repository}"
IMAGE=${IMAGE:-webgpu-rig:pub}
BASE=${BASE:-debian@sha256:997c04a52349d8976ccf776203074a1b4234bdae09b678917c9a73e34f1d1669}
NAME=${IMAGE%%:*}-build
mkdir -p "$WORK/rigout"
status=0
docker run --name "$NAME" --pull=never --ulimit core=1 --cpus 4 --platform linux/amd64 \
    --add-host repo.sparkyos.org:127.0.0.1 \
    -v "$REPO":/repo:ro -v "$APTX":/aptx:ro -v "$HERE":/rig:ro -v "$WORK/rigout":/rigout \
    -v /etc/ssl/certs/ca-certificates.crt:/run/host-ca.crt:ro -v "$HTTPS_APT":/run/https-only-apt.sh:ro \
    "$BASE" sh -c 'sh /run/https-only-apt.sh && bash /rig/image-inside.sh' > "$WORK/rigout/image-build.log" 2>&1 || status=$?
docker inspect -f '{{.Id}}' "$NAME" >> "${LOG_DIR:-$WORK}/container-ids"
echo "container exit status: $status"
[ "$status" = 0 ] && docker commit --change 'CMD ["/bin/bash"]' --change 'USER 1000:1000' "$NAME" "$IMAGE"
docker rm "$NAME" > /dev/null
exit "$status"
