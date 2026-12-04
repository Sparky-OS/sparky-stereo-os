#!/bin/bash
# A core limit of exactly 1 suppresses the piped core helper; a zero limit does not.
# install-proof.sh REPO_DIR DEB...: the entries installed by apt in the published set, and the hardware layer upgraded, each step a
# rig image the logins then run from with the network off (queue row 602). REPO_DIR receives a flat apt repository of the given
# .deb files (dpkg-scanpackages, every version kept) with a Release whose Origin is the edition's ("Sparky Stereo OS"): the rig's
# pin puts that origin at 1001, so a repository of another origin would lose to the published tree, whatever its versions.
# Steps (each logged in $LOGS):
#   hw050:   the published rig + sparky-stereo-hardware 0.1.50+lc1 (the round's pool), nothing else asked: the upgrade's start
#   red:     hw050 + the three entry packages, by apt
#   green:   the published rig + sparky-stereo-hardware 0.1.53+lc1 + the three entry packages, by apt
#   upgrade: red, then apt upgrades sparky-stereo-hardware: the plan's Inst and Remv lines first (-s), then the run
# Env: DOCKER_HOST, CONTAINER_IDS, PUBLISHED (the signed published tree, mounted at /repo as the rig's sources expect),
#      HTTPS_ONLY_APT, BUILDER (an image with dpkg-dev), RIG_IMAGE (tray602-rig:published), LOGS, PREFIX (tray602).
set -euo pipefail
REPO=$(mkdir -p "${1:?repository folder}" && cd "$1" && pwd); shift
: "${CONTAINER_IDS:?}" "${PUBLISHED:?}" "${HTTPS_ONLY_APT:?}" "${BUILDER:?}" "${RIG_IMAGE:?}" "${LOGS:?}"
P=${PREFIX:-tray602}
mkdir -p "$LOGS"
for deb in "$@"; do cp -p "$deb" "$REPO/"; done
c=$P-scanrepo
docker create --name "$c" --ulimit core=1 --cpus 2 --network none --user "$(id -u):$(id -g)" \
	--mount "type=bind,src=$REPO,dst=/r" "$BUILDER" sh -c 'cd /r && dpkg-scanpackages --multiversion . /dev/null > Packages 2> scan.log && xz -k -f Packages' > /dev/null
docker inspect -f '{{.Id}}' "$c" >> "$CONTAINER_IDS"; docker start -a "$c"; docker container rm -f "$c" > /dev/null
python3 -I - "$REPO" <<'EOF'
import hashlib, os, sys, time
r = sys.argv[1]
lines = ["Origin: Sparky Stereo OS", "Label: Sparky Stereo OS stage (queue row 602)", "Suite: stage", "Codename: stage",
         "Architectures: amd64 all", "Date: " + time.strftime("%a, %d %b %Y %H:%M:%S UTC", time.gmtime()), "SHA256:"]
for name in ("Packages", "Packages.xz"):
    data = open(os.path.join(r, name), "rb").read()
    lines.append(f" {hashlib.sha256(data).hexdigest()} {len(data)} {name}")
open(os.path.join(r, "Release"), "w").write("\n".join(lines) + "\n")
EOF
# step NAME FROM_IMAGE SCRIPT: one apt step in a container of FROM_IMAGE with the network on (https only), committed as $P-rig:NAME
step() {
	local name=$1 from=$2 script=$3 c=$P-apt-$1
	docker create --name "$c" --ulimit core=1 --cpus 4 \
		--mount type=bind,src=/etc/ssl/certs/ca-certificates.crt,dst=/run/host-ca.crt,readonly \
		--mount "type=bind,src=$HTTPS_ONLY_APT,dst=/run/https-only-apt.sh,readonly" \
		--mount "type=bind,src=$PUBLISHED,dst=/repo,readonly" --mount "type=bind,src=$REPO,dst=/stage,readonly" \
		--mount "type=bind,src=$LOGS,dst=/logs" "$from" bash -c '
set -euo pipefail; export DEBIAN_FRONTEND=noninteractive
sh /run/https-only-apt.sh > /dev/null
echo "deb [trusted=yes] file:/stage ./" > /etc/apt/sources.list.d/zz-stage.list
apt-get -y update > /logs/'"$name"'-update.txt 2>&1
'"$script"'
rm /etc/apt/sources.list.d/zz-stage.list
dpkg-query -W -f "\${Package} \${Version} \${db:Status-Abbrev}\n" > /logs/'"$name"'-packages.txt
apt-get clean
chown -R '"$(id -u):$(id -g)"' /logs' > /dev/null
	docker inspect -f '{{.Id}}' "$c" >> "$CONTAINER_IDS"
	local status=0; docker start -a "$c" || status=$?
	if [ "$status" = 0 ]; then docker commit -c 'ENTRYPOINT []' -c 'CMD ["/bin/bash"]' "$c" "$P-rig:$name" > /dev/null; fi
	docker container rm -f "$c" > /dev/null
	echo "step $name: exit $status"
	return "$status"
}
ENTRIES="sparky-stereo-lights sparky-stereo-graphics-card sparky-stereo-lights-common"
step hw050 "$RIG_IMAGE" 'apt-get -s install sparky-stereo-hardware=0.1.50+lc1 > /logs/hw050-plan.txt 2>&1
apt-get -y install sparky-stereo-hardware=0.1.50+lc1 > /logs/hw050-install.txt 2>&1'
step red "$P-rig:hw050" 'apt-get -s install '"$ENTRIES"' > /logs/red-plan.txt 2>&1
apt-get -y install '"$ENTRIES"' > /logs/red-install.txt 2>&1'
step green "$RIG_IMAGE" 'apt-get -s install sparky-stereo-hardware=0.1.53+lc1 '"$ENTRIES"' > /logs/green-plan.txt 2>&1
apt-get -y install sparky-stereo-hardware=0.1.53+lc1 '"$ENTRIES"' > /logs/green-install.txt 2>&1'
# the upgrade as an update gives it: only-upgrade of the hardware layer (the rest of Debian testing moves every day and is not
# this change); then the whole upgrade's plan, for its Remv lines
step upgrade "$P-rig:red" 'apt-get -s install --only-upgrade sparky-stereo-hardware > /logs/upgrade-plan.txt 2>&1
apt-get -s dist-upgrade > /logs/upgrade-dist-plan.txt 2>&1
apt-get -y install --only-upgrade sparky-stereo-hardware > /logs/upgrade-install.txt 2>&1'
