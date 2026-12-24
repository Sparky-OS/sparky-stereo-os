#!/bin/bash
# rows.sh OUT ROOT_IMG AIR_DIR [CRASH_IMAGE]: every row of the two-computers bench on one build, one case after the other, each in
# its own folder under OUT, then summary.py OUT > OUT/summary.txt. Run it once with the published build's disk and once
# with the candidate's; the air (start-air.sh AIR_DIR, relay sockets a b c) is started before and stays up.
# Rows: idle (ten minutes, nobody acts, then B's switch), person (A's person pairs, ping, sound to B, end, new login),
# accept (an unasked request accepted, if one comes), bonded-speakers (the link after a pairing, each computer with its
# own chosen output), bonded-person-speakers (the same after a pairing a person started), headset-speakers (a headset
# stand-in beside A's own output), decline-connect (Do Not Pair, then Bluetooth's own Connect on a paired computer),
# switch (KDE Connect's switch with both names, bluetoothd running), roles-a, roles-b and roles-a-headset-b (what each
# computer gets when A's or B's person presses Connect, both with an output and an input of their own nobody chose; the
# last with a headset already on B; headset-b-quiet the same with no tone, for the state after Disconnect), profile-a (A's
# person connects only sound toward B: does B play it?), and with CRASH_IMAGE the switch called with the display name and with a name nothing
# has (crash-in-container.sh in Docker as uid 1000 under gdb).
# PUBLISHED=1 for the published build's disk: the roles rows then pair by the unasked request (it has no person's way).
# Needs RIG_KEY. For the crash rows: DOCKER_HOST as the machine wants it; CONTAINER_PREFIX names the containers
# (default bt2c) and CONTAINER_IDS, when set, is a file each container's full id is appended to before it is removed.
# Takes about 85 minutes per build. OUT is at most 70 bytes long: QEMU's sockets go in each case's folder (start-pair.sh).
set -uo pipefail
OUT=${1:?output folder}; IMG=${2:?root image}; AIR=${3:?air folder}; CRASH_IMAGE=${4:-}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"
run() {
	local name=$1; shift
	echo "== $name $(date -u +%H:%M:%S)"
	"$@" "$OUT/$name" "$IMG" "$AIR" >"$OUT/$name.out" 2>&1
	echo "exit $?" >>"$OUT/$name.out"
	"$HERE/stop-pair.sh" "$OUT/$name" >/dev/null 2>&1
}
run idle "$HERE/case-idle.sh"
run person "$HERE/case-person.sh"
# STAGGER (kdeconnect-up.sh): the published build's unasked request completes only when the two daemons' rounds are out of step
run accept env STAGGER=15 "$HERE/case-accept.sh"
run bonded-speakers env STAGGER=15 SPEAKERS=1 "$HERE/case-bonded-link.sh"
# the same after a pairing a person started (the published build has no such way: its row says so)
run bonded-person-speakers env SPEAKERS=1 BONDED_MODE=person "$HERE/case-bonded-link.sh"
run headset-speakers env SPEAKERS=1 "$HERE/case-headset.sh"
run decline-connect "$HERE/case-decline-connect.sh"
run switch "$HERE/case-switch.sh"
roles=(); [ -n "${PUBLISHED:-}" ] && roles=(UNASKED=1)
run roles-a env "${roles[@]}" WHO=a "$HERE/case-connect-roles.sh"
run roles-b env "${roles[@]}" WHO=b "$HERE/case-connect-roles.sh"
run roles-a-headset-b env "${roles[@]}" WHO=a HEADSET_ON_B=1 "$HERE/case-connect-roles.sh"
run headset-b-quiet env "${roles[@]}" WHO=a HEADSET_ON_B=1 TONE_FROM=0 TONE_ON=0 "$HERE/case-connect-roles.sh"
run profile-a env "${roles[@]}" WHO=a PROFILE=a2dp-sink "$HERE/case-connect-roles.sh"
if [ -n "$CRASH_IMAGE" ]; then
	for call in Bluetooth Bluetoothh; do
		echo "== crash-$call $(date -u +%H:%M:%S)"
		W=$OUT/crash-$call; mkdir -p "$W"   # the container's uid 1000 writes here: run as that uid
		N=${CONTAINER_PREFIX:-bt2c}-rows-crash-$call-$$
		docker create --name "$N" --ulimit core=1 --network none --user 1000:1000 -e "CALL_NAME=$call" \
			-v "$W":/work -v "$HERE/crash-in-container.sh":/run/crash.sh:ro "$CRASH_IMAGE" bash /run/crash.sh >/dev/null
		[ -n "${CONTAINER_IDS:-}" ] && docker inspect -f '{{.Id}}' "$N" >>"$CONTAINER_IDS"
		timeout 300 docker start -a "$N" >"$W/container.out" 2>&1
		docker rm "$N" >/dev/null
	done
fi
python3 -I "$HERE/summary.py" "$OUT" >"$OUT/summary.txt"
echo "rows done $(date -u +%H:%M:%S): $OUT/summary.txt"
