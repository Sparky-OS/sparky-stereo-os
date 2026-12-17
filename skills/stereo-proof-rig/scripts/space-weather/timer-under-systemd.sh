#!/bin/bash
# SPDX-License-Identifier: MIT
# timer-under-systemd.sh IMAGE OUT: sparky-stereo-spaceweather's timer under a real user manager (queue row 857), in a
# throwaway container of IMAGE (one with the package installed) with systemd as PID 1, the welcome rig's way
# (welcome-login/unit-case.sh: a private cgroup namespace, writable cgroups, never privileged); dbus-user-session, which a
# rig image may lack, is installed from Debian first. NOAA's host names point at the container's own loopback, so a
# request is refused there and nothing reaches the agency. timer-under-systemd-inner.sh's lines and verdict in OUT.
# Environment: DOCKER_HOST, CONTAINER_IDS, HTTPS_ONLY_APT (/K3D/partners/https-only-apt.sh), REPO (the edition's tree),
# NAME_PREFIX.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
IMG=$1; OUT=$(mkdir -p "$2" && cd "$2" && pwd)
: "${CONTAINER_IDS:?}" "${HTTPS_ONLY_APT:?}" "${REPO:?}"
name=${NAME_PREFIX:-rig}-timer-$$
docker run -d --name "$name" --ulimit core=1 --cpus 2 --cgroupns=private --security-opt writable-cgroups=true \
	--add-host services.swpc.noaa.gov:127.0.0.1 --add-host www.swpc.noaa.gov:127.0.0.1 \
	--tmpfs /run --tmpfs /tmp --mount "type=bind,src=$REPO,dst=/repo,readonly" \
	--mount type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=$HERE,dst=/t,readonly" "$IMG" /lib/systemd/systemd > /dev/null
docker inspect -f '{{.Id}}' "$name" >> "$CONTAINER_IDS"
for i in $(seq 30); do docker exec "$name" systemctl is-system-running 2>/dev/null | grep -q -E 'running|degraded' && break; sleep 1; done
docker exec "$name" sh -c 'sh /run/https-only-apt.sh >/dev/null && apt-get -qq update >/dev/null 2>&1 && DEBIAN_FRONTEND=noninteractive apt-get -qq -y --no-install-recommends install dbus-user-session >/dev/null 2>&1 && dpkg-query -W dbus-user-session systemd sparky-stereo-spaceweather' > "$OUT/setup.txt" 2>&1
docker exec "$name" bash /t/timer-under-systemd-inner.sh > "$OUT/test.txt" 2>&1; status=$?
docker rm -f "$name" > /dev/null
if tail -1 "$OUT/test.txt" | grep -q -E '^[0-9]+ passed, [0-9]+ failed$'; then echo "$(tail -1 "$OUT/test.txt"): $OUT/test.txt"
else echo "timer-under-systemd did not finish (status $status): $OUT/test.txt"; [ "$status" = 0 ] && status=2; fi
exit "$status"
