#!/bin/bash
# The real-driver camera rig (row 682): boot the guest in a container (the caller's user, /dev/kvm only, no network, 4 CPUs),
# the root image read only with a throwaway overlay per boot; this rig's scripts folder shared as the kit, the run's folder
# read-write, and each package set read only. Adapted from row 681's guest-run.sh.
# usage: guest-run.sh start | stop | wait [SECONDS]
# Environment: DOCKER_HOST, GUEST (guest-build.sh's output folder), RUN (the run's folder: set.list, cmd/, console.log),
# PREFIX (default cm682b-), IMAGE (default PREFIXtools:forky), IDS (the file that gets the container's full id),
# SET_stage, SET_held, SET_kamoso61, SET_probe, SET_next, SET_c7, SET_c8, SET_c9, SET_c12, SET_x32, SET_dbg (host folders shared read
# only under those names, each optional),
# KERNEL_EXTRA (more of the guest kernel's command line, for example slub_debug=FZPU kfence.sample_interval=5).
# GUEST_SMP (virtual processors, default 4; 1 slows the guest, as continuation 9's proof that the camera's stop does not
# depend on a program's speed). GUEST_MEM (MiB, default 8192: Kamoso's effects drawer at MJPG 2592x1944 takes 3.5 to 4.2 GiB on the software renderer, and a
# 6 GiB guest without swap killed it; continuation 8).
set -euo pipefail
: "${DOCKER_HOST:?the socket}"
G=${GUEST:?guest-build.sh output}; RUN=${RUN:?the run folder}; IDS=${IDS:?file for container ids}
P=${PREFIX:-cm682b-}
K=$(cd "$(dirname "$0")/.." && pwd)
name=${P}guest
case ${1:?start, stop or wait} in
start)
	mkdir -p "$RUN/cmd" "$RUN/q"
	rm -f "$RUN/q/qmp.sock" "$RUN/console.log"
	kvm_gid=$(stat -c %g /dev/kvm)
	vols=(-v "$G":/g:ro -v "$K":/kit:ro -v "$RUN":/results)
	shares=(-virtfs local,path=/kit,mount_tag=kit,security_model=none,readonly=on
		-virtfs local,path=/results,mount_tag=results,security_model=none)
	for s in stage held kamoso61 probe next c7 c8 c9 c12 x32 dbg; do
		v=SET_$s
		[ -n "${!v:-}" ] || continue
		# Docker makes a missing bind-mount source as root (an empty root-owned stage-c7 appeared that way, and a stage
		# script then refused to make the stage): a set folder that does not exist is said and not shared
		[ -d "${!v}" ] || { echo "set folder ${!v} ($s) does not exist: not shared"; continue; }
		vols+=(-v "${!v}:/sets/$s:ro")
		shares+=(-virtfs "local,path=/sets/$s,mount_tag=$s,security_model=none,readonly=on")
	done
	docker rm -f "$name" >/dev/null 2>&1 || true
	docker run -d --name "$name" --pull=never --ulimit core=1 --cpus 4 --network none --user "$(id -u):$(id -g)" \
		--group-add "$kvm_gid" --device /dev/kvm "${vols[@]}" \
		"${IMAGE:-${P}tools:forky}" qemu-system-x86_64 -enable-kvm -cpu host -m "${GUEST_MEM:-8192}" -smp "${GUEST_SMP:-4}" -no-reboot \
		-display none -vga none -nic none -serial file:/results/console.log \
		-qmp unix:/results/q/qmp.sock,server=on,wait=off \
		-kernel /g/vmlinuz -initrd /g/initrd.img -append "console=ttyS0 root=/dev/vda rw panic=-1 ${KERNEL_EXTRA:-}" \
		-drive file=/g/root.ext4,if=virtio,format=raw,snapshot=on "${shares[@]}" >/dev/null
	docker inspect -f '{{.Id}}' "$name" >>"$IDS"
	echo "started $name $(date -u +%FT%TZ)"
	;;
wait)
	t=${2:-300}
	for _ in $(seq 1 "$t"); do grep -q 'RIG READY' "$RUN/console.log" 2>/dev/null && { echo "guest ready $(date -u +%FT%TZ)"; exit 0; }; sleep 1; done
	echo "guest not ready after $t s"; tail -n 30 "$RUN/console.log" 2>/dev/null; exit 1
	;;
stop)
	docker inspect -f '{{.Id}}' "$name" >>"$IDS" 2>/dev/null || true
	docker rm -f "$name" >/dev/null 2>&1 || true
	echo "stopped $name $(date -u +%FT%TZ)"
	;;
esac
