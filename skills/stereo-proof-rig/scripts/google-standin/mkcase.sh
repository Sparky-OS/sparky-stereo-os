#!/bin/bash
# mkcase.sh BASE TAG [DEB...]: a case image over the rig layer: numpy for the captures, then the given packages installed
# by apt from their files, with the published round r1127a as a file: source, Debian testing and the edition's pins; apt's
# plan (Inst and Remv lines) and the installed versions are written to LOGDIR.
# Env: DOCKER_HOST, REPO (published tree), HTTPS_ONLY_APT, CONTAINER_IDS, LOGDIR.
set -euo pipefail
BASE=${1:?base}; TAG=${2:?tag}; shift 2
: "${REPO:?}" "${HTTPS_ONLY_APT:?}" "${CONTAINER_IDS:?}" "${LOGDIR:?}"
mkdir -p "$LOGDIR"; DEBS=$(mktemp -d "$LOGDIR/debs.XXXX"); for d in "$@"; do cp "$d" "$DEBS/"; done
NAME=${PREFIX:-standin}-mkcase-$$
docker create --name "$NAME" --ulimit core=1 --platform linux/amd64 --cpus 2 --user 0 \
	--add-host repo.sparkyos.org:127.0.0.1 --add-host d2server:127.0.0.1 \
	--mount type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly \
	--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
	--mount "type=bind,src=$REPO,dst=/repo,readonly" --mount "type=bind,src=$DEBS,dst=/debs,readonly" --mount "type=bind,src=$LOGDIR,dst=/logs" \
	"$BASE" sh -c '
set -e; export DEBIAN_FRONTEND=noninteractive
sh /run/https-only-apt.sh
apt-get -y update > /logs/update.txt 2>&1
apt-get -y --no-install-recommends install python3-numpy > /logs/numpy.txt 2>&1
set -- /debs/*.deb
if [ -e "$1" ]; then
	apt-get -s -y --no-install-recommends install "$@" > /logs/plan.txt 2>&1
	grep -E "^(Inst|Remv)" /logs/plan.txt > /logs/plan-lines.txt || true
	apt-get -y --no-install-recommends install "$@" > /logs/install.txt 2>&1
	for d in "$@"; do dpkg-deb -f "$d" Package; done | xargs dpkg-query -W -f "\${Package} \${Version}\n" > /logs/installed.txt
fi
rm -f /etc/apt/sources.list.d/sparky-stereo.sources
apt-get clean; rm -rf /var/lib/apt/lists/*
chown -R 1000:1000 /logs'
docker inspect -f '{{.Id}}' "$NAME" >> "$CONTAINER_IDS"
status=0; docker start -a "$NAME" || status=$?
[ "$status" = 0 ] || { docker rm -f "$NAME" >/dev/null; echo "case image failed ($status): $LOGDIR" >&2; exit "$status"; }
docker commit -c 'ENTRYPOINT []' -c 'CMD ["/bin/bash"]' "$NAME" "$TAG" >/dev/null
docker rm -f "$NAME" >/dev/null
rm -rf "$DEBS"
echo "built $TAG"
