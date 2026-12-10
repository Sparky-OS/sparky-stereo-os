#!/bin/bash
# mknoplugin.sh FROM TAG: FROM with plasma-wallpaper-stereo-image removed by dpkg with --force-depends (the look still
# names its type and Depends on it: the state a person meets when the type's package is gone), committed as TAG; LOGS
# gets the dpkg output and the remaining wallpaper types. Container PREFIX-noplugin-PID, its ID appended to
# CONTAINER_IDS, removed also when a step fails. Environment: DOCKER_HOST, CONTAINER_IDS, PREFIX, LOGS.
set -euo pipefail
FROM=$1; TAG=$2
: "${CONTAINER_IDS:?}" "${PREFIX:?}" "${LOGS:?}"
mkdir -p "$LOGS"; LOGS=$(cd "$LOGS" && pwd)
name=${PREFIX}noplugin-$$
cleanup() { docker rm -f "$name" > /dev/null 2>&1 || true; }
trap cleanup EXIT
docker create --name "$name" --pull=never --ulimit core=1 --cpus 2 --network none --user 0 --mount "type=bind,src=$LOGS,dst=/logs" "$FROM" \
	sh -c 'dpkg -r --force-depends plasma-wallpaper-stereo-image > /logs/dpkg.txt 2>&1; ls /usr/share/plasma/wallpapers > /logs/wallpapers.txt' > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
docker start -a "$name"
docker commit "$name" "$TAG" > /dev/null
echo "built $TAG"
