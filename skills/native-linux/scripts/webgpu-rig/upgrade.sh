#!/bin/bash
# The WebGPU rig (row 820): the upgrade proof. A local index of the built packages (copies, never links; Origin
# "Sparky Stereo OS", so the edition's pin ranks it as the edition's own), then upgrade-inside.sh in a throwaway container
# with no network: profiles made on the published browser, apt from the published tree to the built packages (its plan,
# Inst and Remv lines kept), the profiles read again. Usage: upgrade.sh OUTDIR
# Env: DOCKER_HOST, REPO (the published tree, its real path), DEBS_DIR (the built .deb files), WORK (scratch for the
# index), LOG_DIR (rows-utc.txt, container-ids), IMAGE (the published-set image, default webgpu-rig:pub), PREFIX.
# Needs apt-ftparchive (apt-utils) where it runs.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd -P)
SCRIPTS=$(cd "$HERE/../../../stereo-proof-rig/scripts" && pwd -P)
: "${DOCKER_HOST:?your Docker socket}" "${REPO:?the published tree}" "${DEBS_DIR:?the built packages}" "${WORK:?scratch}" "${LOG_DIR:?logs}"
OUT=${1:?outdir}
R=$WORK/upgrade-repo
rm -rf "$R" "$OUT" && mkdir -p "$R" "$OUT" "$LOG_DIR"
cp "$DEBS_DIR"/*.deb "$R"/
(cd "$R" && apt-ftparchive packages . > Packages && apt-ftparchive -o APT::FTPArchive::Release::Origin="Sparky Stereo OS" \
    -o APT::FTPArchive::Release::Label="built packages under test" release . > Release)
name=${PREFIX:-webgpu-}upgrade
start=$(date -u --iso-8601=seconds)
status=0
docker run --name "$name" --pull=never --ulimit core=1 --cpus 4 --memory 16g --shm-size 2g --platform linux/amd64 --network none \
    --user 0:0 -v "$REPO":/repo:ro -v "$R":/stagerepo:ro -v "$HERE":/rig:ro \
    -v "$SCRIPTS/web-cad-viewer/marionette.py":/rig-lib/marionette.py:ro -v "$OUT":/out \
    "${IMAGE:-webgpu-rig:pub}" bash /rig/upgrade-inside.sh > "$OUT/container.log" 2>&1 || status=$?
end=$(date -u --iso-8601=seconds)
docker inspect -f '{{.Id}}' "$name" >> "$LOG_DIR/container-ids"
docker rm "$name" > /dev/null
printf '%s\t%s\t%s\t%s\t%s\texit %s\n' upgrade none "${IMAGE:-webgpu-rig:pub}" "$start" "$end" "$status" >> "$LOG_DIR/rows-utc.txt"
echo "upgrade $start $end exit $status"
