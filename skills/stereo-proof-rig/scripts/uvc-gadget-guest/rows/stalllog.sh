#!/bin/bash
# Row 682, continuation 10 (diagnosis): PipeWire's link, node, video adapter and V4L2 logs at debug level over another row
# (STALL_ROW, default kamosocap: Kamoso in one camera state, KAMOSO_STATES, default never), written to files: journald limits
# a service's rate and drops most of a debug log, and the stall's lines are the ones it would drop. Each start of PipeWire
# logs to its own file (a start after a crash would empty the file otherwise); all of them, in order, are kept as
# /results/pw-stall.log.gz beside the feeder's log (every UVC probe the device answered), read on the host with c10's stall
# tools. One such row per boot (the folder is the guest's /home/person/pw-stall). Run it after rows/suspendidle.sh for the
# case where PipeWire suspends the node as it goes idle; alone it shows WirePlumber's suspend.
# STALL_DEBUG replaces the topics (default pw.link:4,pw.node:4,spa.videoadapter:4,spa.v4l2:4).
. /kit/uvc-gadget-guest/rows/common.sh
D=/home/person/.config/systemd/user/pipewire.service.d
F=/home/person/pw-stall
P mkdir -p $D $F
# PIPEWIRE_LOG alone is ignored under systemd: PipeWire takes the journal's logger unless PIPEWIRE_LOG_SYSTEMD is false
printf '[Service]\nEnvironment=PIPEWIRE_DEBUG=%s\n' "${STALL_DEBUG:-pw.link:4,pw.node:4,spa.videoadapter:4,spa.v4l2:4}" | P tee $D/stall-log.conf >/dev/null
P tee -a $D/stall-log.conf >/dev/null <<'CONF'
Environment=PIPEWIRE_LOG=/home/person/pw-stall/pw.log
Environment=PIPEWIRE_LOG_SYSTEMD=false
Environment=PIPEWIRE_LOG_TIMESTAMP=local
ExecStartPre=/bin/sh -c '[ -s /home/person/pw-stall/pw.log ] && mv /home/person/pw-stall/pw.log /home/person/pw-stall/pw.log.$$(date +%%s%%N) || true'
CONF
P systemctl --user daemon-reload
P systemctl --user restart pipewire wireplumber
sleep 3
bash "$K/guest/gadget.sh" unplug >/dev/null; bash "$K/guest/gadget.sh" plug >/dev/null
for _ in $(seq 1 40); do [ -n "$(cam_field node.name)" ] && break; sleep 0.5; done
echo "stalllog: ${STALL_ROW:-kamosocap} with the debug log since $(date -u +%T.%N | cut -c1-12) UTC (the guest's local time is $(date +%Z)); camera $(cam_field node.name)"
KAMOSO_STATES=${KAMOSO_STATES:-never} bash "$K/rows/${STALL_ROW:-kamosocap}.sh"
P rm -f $D/stall-log.conf
P systemctl --user daemon-reload
logs=$(ls $F/pw.log.* 2>/dev/null | sort; [ -f $F/pw.log ] && echo $F/pw.log)
echo "stalllog: $(echo $logs | wc -w) log file(s) (one per start of PipeWire), $(cat $logs | wc -c) bytes, $(cat $logs | grep -c 'init -> negotiating') negotiations, $(cat $logs | grep -c 'updating peer formats') re-reads of the follower's formats"
# the guest has gzip, not xz
cat $logs | gzip -1 >/results/pw-stall.log.gz
[ -s /results/pw-stall.log.gz ]
row stalllog $? "PipeWire's debug log over ${STALL_ROW:-kamosocap} kept in pw-stall.log.gz"
