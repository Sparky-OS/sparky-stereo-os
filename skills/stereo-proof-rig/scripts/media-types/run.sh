#!/bin/bash
# SPDX-License-Identifier: MIT
# run.sh RIG_IMAGE SAMPLES PROBE_DIR OUT STEP [LIST]: one container of the rig image, as the person (uid 1000), no network.
#   STEP inventory   inventory.sh into OUT/inventory
#   STEP probe       media-probe over every file of LIST (paths inside the container, /samples/...) into OUT/probe.jsonl
#   STEP session     session.sh over LIST into OUT/session (Stereo KWin --virtual, PipeWire with a null sink)
#   STEP decoder     decoder-row.sh over ROW_FILE into OUT/row (a memory filesystem while it runs, then copied)
#   STEP shell       a command given in CMD
# Env: CARD (none: Mesa's software renderer; nvidia: CDI nvidia.com/gpu=0; amd: /dev/dri/renderD128 with RENDER_GID;
#      both: the two together),
#      LIMIT (seconds; the container is stopped after it, default 1800), WAIT, REC, KSD, SHIFT (session.sh), NAME_PREFIX,
#      CONTAINER_IDS (file the container's full ID is added to), STAGE_DEBS (folder of .deb files installed first, as root,
#      with dpkg; for a row on staged packages), PRELOAD and CENSUS (decoder-row.sh).
set -uo pipefail
IMG=${1:?image}; SAMPLES=$(cd "${2:?samples}" && pwd); PROBE=$(cd "${3:?probe dir}" && pwd); OUT=${4:?out}; STEP=${5:?step}; LIST=${6:-}
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd); TOOLS=$(cd "$HERE/.." && pwd); SKILLS=$(cd "$HERE/../../.." && pwd)
NAME=${NAME_PREFIX:-media-rig}-$STEP-$$
# kwin_wayland carries the file capability CAP_SYS_NICE: without it in the bounding set its start fails with EPERM
gpu=(); user=(--user 1000:1000); caps=(--cap-add SYS_NICE)
case ${CARD:-none} in
	nvidia) gpu=(--device nvidia.com/gpu=0 --group-add "${RENDER_GID:?render group id}") ;;
	amd) gpu=(--device /dev/dri/renderD128 --group-add "${RENDER_GID:?render group id}") ;;
	# a machine with two cards: NVIDIA through CDI and the AMD render node (AMD_NODE), as a hybrid desktop has them
	both) gpu=(--device nvidia.com/gpu=0 --device "${AMD_NODE:-/dev/dri/renderD128}" --group-add "${RENDER_GID:?render group id}") ;;
	none) gpu=(-e LIBGL_ALWAYS_SOFTWARE=1) ;; # no render node: KWin cancels every capture (ScreenShot2 Cancelled)
esac
stage=(); pre=""
if [ -n "${STAGE_DEBS:-}" ]; then
	stage=(--mount "type=bind,src=$(cd "$STAGE_DEBS" && pwd),dst=/stage,readonly"); user=(--user 0:0)
	pre='dpkg -i /stage/*.deb > /out/stage-install.txt 2>&1 || { tail -20 /out/stage-install.txt; exit 1; }; dpkg-query -W -f "\${Package}\t\${Version}\n" > /out/packages-after-stage.tsv; exec setpriv --reuid=1000 --regid=1000 --keep-groups bash -c "$0"'
fi
case $STEP in
	inventory) cmd='bash /media-types/inventory.sh /out/inventory' ;;
	probe) cmd='mkdir -p /out/thumbs; export HOME=/out/probe-home XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_MENU_PREFIX=plasma- QT_QPA_PLATFORM=offscreen; mkdir -p $HOME; kbuildsycoca6 > /out/probe-sycoca.log 2>&1; THUMBDIR=/out/thumbs xargs -d "\n" -a /list /probe/media-probe > /out/probe.jsonl 2> /out/probe.err' ;;
	session) cmd='WAIT=${WAIT:-8} REC=${REC:-5} TOOLS=/tools HERE=/media-types bash /media-types/session.sh /list /out/session' ;;
	decoder) cmd='TOOLS=/tools HERE=/media-types bash /media-types/decoder-row.sh "$ROW_FILE" /out/row' ;;
	shell) cmd=${CMD:?command} ;;
esac
listm=(); [ -n "$LIST" ] && listm=(--mount "type=bind,src=$(cd "$(dirname "$LIST")" && pwd)/$(basename "$LIST"),dst=/list,readonly")
rm -f "$OUT/cid-$STEP"
started=$(date -u +%FT%TZ)
timeout --kill-after=20 "${LIMIT:-1800}" docker run --rm --cidfile "$OUT/cid-$STEP" --name "$NAME" --pull=never --ulimit core=1 --platform linux/amd64 --cpus 4 --network none \
	--shm-size 1g "${user[@]}" "${caps[@]}" "${gpu[@]}" "${stage[@]}" "${listm[@]}" \
	-e "WAIT=${WAIT:-8}" -e "REC=${REC:-5}" -e "KSD=${KSD:-}" -e "SHIFT=${SHIFT:-}" -e "PRIVACY_ASKED=${PRIVACY_ASKED:-1}" \
	-e "ROW_FILE=${ROW_FILE:-}" -e "COPY_BACK=${COPY_BACK:-}" -e "OTHER_GPU=${OTHER_GPU:-}" -e "SECOND_FILE=${SECOND_FILE:-}" -e "SECOND_WAIT=${SECOND_WAIT:-}" -e "DEFAULT_APP=${DEFAULT_APP:-}" -e "PLAYER_COMM=${PLAYER_COMM:-}" -e "TRACE_PATHS=${TRACE_PATHS:-}" -e "VLC_HW=${VLC_HW:-}" -e "PLAYERS_GPU=${PLAYERS_GPU:-}" -e "DESKTOP_CARD=${DESKTOP_CARD:-}" -e "ROW_LANG=${ROW_LANG:-}" -e "OPEN_WITH=${OPEN_WITH:-}" -e "PLAYER_LOG_RULES=${PLAYER_LOG_RULES:-}" -e "START_AT=${START_AT:-4}" -e "MEASURE=${MEASURE:-20}" \
	-e "PRELOAD=${PRELOAD:-}" -e "CENSUS=${CENSUS:-}" -e "VLCRC=${VLCRC:-}" -e "VLCRC_SEED=${VLCRC_SEED:-}" \
	--tmpfs /run/row:rw,size=1g,mode=1777 \
	--mount "type=bind,src=$SAMPLES,dst=/samples,readonly" --mount "type=bind,src=$PROBE,dst=/probe,readonly" \
	--mount "type=bind,src=$HERE,dst=/media-types,readonly" --mount "type=bind,src=$TOOLS,dst=/tools,readonly" \
	--mount "type=bind,src=$SKILLS,dst=/skills,readonly" --mount "type=bind,src=$OUT,dst=/out" \
	"$IMG" bash -c "${pre:+$pre; }$cmd" "$cmd"
status=$?
ended=$(date -u +%FT%TZ)
cat "$OUT/cid-$STEP" >> "${CONTAINER_IDS:-/dev/null}" 2>/dev/null; echo >> "${CONTAINER_IDS:-/dev/null}"
if [ "$status" = 124 ] || [ "$status" = 137 ]; then docker rm -f "$NAME" > /dev/null 2>&1; fi
printf '%s\t%s\t%s\t%s\tcard=%s\texit=%s\n' "$STEP" "$started" "$ended" "$NAME" "${CARD:-none}" "$status" | tee -a "$OUT/rows.tsv"
exit "$status"
