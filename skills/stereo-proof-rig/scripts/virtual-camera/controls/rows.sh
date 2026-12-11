#!/bin/bash
# The rows of rows 678 and 682, as uid 1000 inside the proof container (inner.sh): a private session bus, PipeWire (its own V4L2
# source opening the rig's user-space cameras through vcam-shim.so) and WirePlumber, the installed sparky-stereo-camera, its command
# and its page's engine (kcm-probe), the problems engine. Each row prints PASS or FAIL with the value it read; GAP is a measurement
# of a program this package does not change (Qt Multimedia, PipeWire). Expectations are those of 0.1.3: on 0.1.2 a FAIL is the red.
# Usage: rows.sh red|green [ROW...] | before-upgrade | after-upgrade | stop
set -u
: "${RUN:?}"
PHASE=${1:?}
shift
ENVFILE=$RUN/env.sh
ROWS=$RUN/rows.txt
STORE=$RUN/home/.config/sparky-stereo-camera/cameras.ini

row() { # row NAME RESULT(0 = as expected) DETAIL
	local s=FAIL
	[ "$2" = 0 ] && s=PASS
	echo "$s $1: $3" | tee -a "$ROWS"
}
gap() { echo "GAP $1: $2" | tee -a "$ROWS"; }
waitfor() { # waitfor SECONDS COMMAND...: polls the state every 0.2 s; status 1 when it never came
	local end=$(($(date +%s) + $1))
	shift
	until "$@" >/dev/null 2>&1; do
		[ "$(date +%s)" -ge "$end" ] && return 1
		sleep 0.2
	done
}
jq_() { python3 -c "import json,sys; d=json.load(sys.stdin); print($1)"; }

start_session() {
	cat >"$ENVFILE" <<EOF
export XDG_RUNTIME_DIR=$RUN/xdg-run XDG_CONFIG_HOME=$RUN/home/.config XDG_STATE_HOME=$RUN/home/.local/state XDG_DATA_HOME=$RUN/home/.local/share
export VCAM_ROOT=$RUN/vcam SHIM=$RUN/vcam/vcam-shim.so QT_QPA_PLATFORM=offscreen QT_MEDIA_BACKEND=ffmpeg LANG=C.UTF-8 LC_ALL=C.UTF-8
export ${RIG_LOCPATH:+LOCPATH=$RIG_LOCPATH} PATH=$RUN/bin:\$PATH KM_TABLE=/hw/share/known-machines.json KM_SYSFS=$RUN/sys-other SPARKY_STEREO_CAMERA_SYSFS=$RUN/sys-other
EOF
	. "$ENVFILE"
	mkdir -p "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME/wireplumber/wireplumber.conf.d" "$XDG_STATE_HOME" "$RUN/bin"
	chmod 700 "$XDG_RUNTIME_DIR"
	# no monitor of WirePlumber's looks for devices: the only cameras are the rig's nodes (nothing of the host is opened)
	printf 'wireplumber.profiles = {\n  main = {\n    monitor.alsa = disabled\n    monitor.alsa-midi = disabled\n    monitor.bluez = disabled\n    monitor.v4l2 = disabled\n    monitor.libcamera = disabled\n  }\n}\n' >"$XDG_CONFIG_HOME/wireplumber/wireplumber.conf.d/90-rig.conf"
	cp /rig/machines/sparky-stereo-known-machines "$RUN/bin/"
	# the pictures the shim streams for MJPG modes (row 682): one JPEG per size of video33's MJPG list, FFmpeg's testsrc2
	for sz in 640x480 1280x720 1920x1080 2592x1944; do
		[ -f "$VCAM_ROOT/frame-$sz.jpg" ] || ffmpeg -loglevel error -f lavfi -i "testsrc2=size=$sz" -frames:v 1 "$VCAM_ROOT/frame-$sz.jpg" 2>>"$RUN/frames.log" || true
	done
	sh /rig/machines/make-sysfs.sh "$RUN/sys-vaio" vaio
	sh /rig/machines/make-sysfs.sh "$RUN/sys-other" other
	dbus-daemon --session --fork --print-address --print-pid --address="unix:path=$XDG_RUNTIME_DIR/bus" >"$RUN/dbus-address"
	echo "export DBUS_SESSION_BUS_ADDRESS=$(head -1 "$RUN/dbus-address")" >>"$ENVFILE"
	. "$ENVFILE"
	sed -n 2p "$RUN/dbus-address" >"$RUN/pids"
	# PROBE_SPA_DIR: a plugin folder whose v4l2/libspa-v4l2.so is a build under test (the daemon creates the camera nodes)
	# PROBE_PW_LIBDIR: a folder whose libpipewire-0.3.so.0 is a build under test, for the daemon only (the link's negotiation)
	env LD_PRELOAD="$SHIM" ${PROBE_SPA_DIR:+SPA_PLUGIN_DIR=$PROBE_SPA_DIR} ${PROBE_PW_LIBDIR:+LD_LIBRARY_PATH=$PROBE_PW_LIBDIR} \
		pipewire >"$RUN/pipewire.log" 2>&1 &
	echo $! >>"$RUN/pids"
	waitfor 20 pw-cli info 0 || { echo "pipewire did not start"; cat "$RUN/pipewire.log"; exit 1; }
	wireplumber >"$RUN/wireplumber.log" 2>&1 &
	echo $! >>"$RUN/pids"
	waitfor 20 sh -c 'pw-cli ls Metadata | grep -q "metadata.name = \"default\""' || { echo "wireplumber did not start"; exit 1; }
	plug 30 cam-imac "FaceTime HD Camera"
	plug 31 cam-a10 "EasyCamera"
	plug 32 cam-flags "Virtual camera flags"
	plug 33 cam-modes "Virtual camera modes"
	plug 34 cam-vaio "Integrated Camera"
	plug 35 cam-held "Virtual camera held"
	# which V4L2 plugin the daemon loaded (the installed one, or PROBE_SPA_DIR's build under test), with its sum
	local pwpid lib
	pwpid=$(sed -n 2p "$RUN/pids")
	lib=$(grep -o '/[^ ]*libspa-v4l2.so' "/proc/$pwpid/maps" | sort -u | head -1)
	echo "== PipeWire's V4L2 plugin: ${lib:-not loaded} $(sha256sum "$lib" 2>/dev/null | cut -c1-16)" | tee -a "$ROWS"
	lib=$(grep -o '/[^ ]*libpipewire-0.3.so[.0-9]*' "/proc/$pwpid/maps" | sort -u | head -1)
	echo "== PipeWire's library in the daemon: ${lib:-not found} $(sha256sum "$lib" 2>/dev/null | cut -c1-16)" | tee -a "$ROWS"
}

node_id() { pw-cli ls Node | python3 -c "
import re,sys
cur=None
for line in sys.stdin:
    m=re.match(r'\s*id (\d+), type PipeWire:Interface:Node',line)
    if m: cur=m.group(1)
    if 'node.name = \"$1\"' in line: print(cur)"; }
plug() { # plug N NAME DESCRIPTION: the camera appears as PipeWire's own V4L2 source node, at its defaults
	# VCAM_ADAPTER=1: the node is made as the Camera page's WirePlumber script makes it (row 682): PipeWire's video adapter with
	# the converter VCAM_CONVERTER (default video.convert.ffmpeg) around the V4L2 source; when that node cannot be made, the
	# camera is made as before with the reason in sparky.camera.converter.error, as the script does
	local common="factory.name=api.v4l2.source node.name=$2 node.description=\"$3\" api.v4l2.path=\"/dev/video$1\" object.path=\"v4l2:/dev/video$1\" media.class=\"Video/Source\" media.role=Camera object.linger=true"
	local conv=${VCAM_CONVERTER:-video.convert.ffmpeg} out
	if [ -n "${VCAM_ADAPTER:-}" ]; then
		out=$(pw-cli create-node adapter "{ video.adapt.converter=$conv sparky.camera.converter=$conv $common }" 2>&1)
		echo "$out" >>"$RUN/nodes.log"
		if ! waitfor 5 sh -c "[ -n \"\$(pw-cli ls Node | grep 'node.name = \"$2\"')\" ]"; then
			out=$(echo "$out" | grep -o -i 'error.*' | head -1 | tr -d '"' | cut -c1-120)
			pw-cli create-node spa-node-factory "{ sparky.camera.converter.error=\"${out:-the adapter with $conv was not made}\" $common }" >>"$RUN/nodes.log" 2>&1
		fi
	else
		pw-cli create-node spa-node-factory "{ $common }" >>"$RUN/nodes.log" 2>&1
	fi
	waitfor 10 sh -c "[ -n \"\$(pw-cli ls Node | grep 'node.name = \"$2\"')\" ]" || echo "node $2 did not appear" | tee -a "$RUN/nodes.log"
}
unplug() { # unplug N NAME: the node goes and the camera forgets its values (a camera starts at its defaults)
	local id
	id=$(node_id "$2")
	[ -n "$id" ] && pw-cli destroy "$id" >>"$RUN/nodes.log" 2>&1
	waitfor 10 sh -c "[ -z \"\$(pw-cli ls Node | grep 'node.name = \"$2\"')\" ]"
	rm -f "$VCAM_ROOT/video$1.state"
}
replug() { unplug "$1" "$2"; plug "$1" "$2" "$3"; }
CLI() { LD_PRELOAD=$SHIM sparky-stereo-camera "$@"; }
KCM() { LD_PRELOAD=$SHIM "$RUN/probes/kcm-probe" "$PLUGIN" "$@" 2>>"$RUN/kcm-probe.err"; }
cid() { CLI controls "$1" | jq_ "[c['id'] for c in d if c['name']=='$2'][0]"; }
cval() { CLI control "$1" "$2" | jq_ "d['value']"; }
modeof() { CLI mode "$1" | jq_ "'%s %d %d %g' % (d['format'], d['width'], d['height'], d['fps'])"; }
store() { python3 /rig/store.py "$STORE" "$1"; }
problems() { # the problems engine's keys of this package that contain TEXT
	sparky-stereo-problems list --json 2>/dev/null | python3 -c "
import json,sys
try: d=json.load(sys.stdin)
except Exception: d=[]
d=d if isinstance(d,list) else d.get('problems',[])
print(' '.join(sorted(p.get('key','') for p in d if p.get('package')=='sparky-stereo-camera' and '$1' in p.get('key',''))))"
}
clear_all() {
	for k in $(problems :); do sparky-stereo-problems clear sparky-stereo-camera "$k" >/dev/null 2>&1; done
	rm -f "$STORE"
}
mark() { echo "MARK $1" >>"$VCAM_ROOT/video$2.log"; }
after_mark() { sed -n "/^MARK $1\$/,\$p" "$VCAM_ROOT/video$2.log"; }

row_imac() {
	clear_all
	replug 30 cam-imac "FaceTime HD Camera"
	local idT idI idB s rc out p
	idT=$(cid cam-imac white_balance_temperature)
	idI=$(cid cam-imac iris_relative)
	idB=$(cid cam-imac brightness)
	CLI control cam-imac brightness 10
	s=$(store FaceTime)
	echo "$s" | jq_ "'$idB' in d['controls']" | grep -q True
	row imac-save-keeps-a-setting $? "store: $s"
	echo "$s" | jq_ "'$idT' in d['controls']" | grep -q False
	row imac-save-not-inactive-white-balance-temperature $? "temperature $idT in the store: $(echo "$s" | jq_ "d['controls'].get('$idT')")"
	echo "$s" | jq_ "'$idI' in d['controls']" | grep -q False
	row imac-save-not-iris-relative $? "iris relative $idI in the store: $(echo "$s" | jq_ "d['controls'].get('$idI')")"
	replug 30 cam-imac "FaceTime HD Camera"
	out=$(CLI apply cam-imac 2>&1)
	rc=$?
	row imac-apply-succeeds $rc "exit $rc: $(echo "$out" | tr '\n' '|')"
	p=$(problems FaceTime)
	[ -z "$p" ]
	row imac-no-problem-kept $? "problems: [${p}]"
	[ "$(cval cam-imac brightness)" = 10 ]
	row imac-setting-applied-at-plug-in $? "brightness $(cval cam-imac brightness)"
}

row_before_upgrade() {
	# 0.1.2 installed: the iMac's state as row 678 found it
	clear_all
	replug 30 cam-imac "FaceTime HD Camera"
	local idT idI s out p
	idT=$(cid cam-imac white_balance_temperature)
	idI=$(cid cam-imac iris_relative)
	CLI control cam-imac brightness 10
	s=$(store FaceTime)
	echo "$s" >"$RUN/store-0.1.2.json"
	echo "$s" | jq_ "'$idT' in d['controls'] and '$idI' in d['controls']" | grep -q True
	row red-reproduced-0.1.2-saves-both $? "store: $s"
	replug 30 cam-imac "FaceTime HD Camera"
	out=$(CLI apply cam-imac 2>&1)
	p=$(problems FaceTime)
	[ "$(echo $p | wc -w)" = 2 ]
	row red-reproduced-0.1.2-two-problems $? "apply: $(echo "$out" | tr '\n' '|'); problems: [$p]"
	sparky-stereo-problems list | head -8 >"$RUN/problems-0.1.2.txt"
	echo "$idT $idI" >"$RUN/imac-ids"
	# the A10 as the main session ran it (2026-11-26): automatic white balance off, the temperature 3000, automatic on again; then a
	# reset (sharpness to the clamped default 100). The store holds the person's 3000, and the next plug-in refuses it with a problem.
	replug 31 cam-a10 "EasyCamera"
	CLI control cam-a10 white_balance_automatic 0
	CLI control cam-a10 white_balance_temperature 3000
	CLI control cam-a10 white_balance_automatic 1
	CLI reset cam-a10
	s=$(store EasyCamera)
	echo "$s" >"$RUN/store-a10-0.1.2.json"
	echo "$s" | jq_ "d['controls'].get('$(cid cam-a10 white_balance_temperature)')=='3000' and 'sharpness' in d['names'].values()" | grep -q True
	row red-reproduced-0.1.2-a10-store-holds-3000-and-sharpness $? "store: $s"
	replug 31 cam-a10 "EasyCamera"
	out=$(CLI apply cam-a10 2>&1)
	p=$(problems EasyCamera)
	[ "$(echo $p | wc -w)" = 1 ]
	row red-reproduced-0.1.2-a10-temperature-refused-with-a-problem $? "apply: $(echo "$out" | grep -v journal | tr '\n' '|'); problems: [$p]"
}

row_after_upgrade() {
	local idT idI s out rc p idT10
	read -r idT idI <"$RUN/imac-ids"
	# the unit applies the saved choice when the camera appears (at login it is already there): the same call
	replug 30 cam-imac "FaceTime HD Camera"
	out=$(CLI apply cam-imac 2>&1)
	rc=$?
	echo "$out" >"$RUN/apply-after-upgrade.txt"
	row upgrade-apply-succeeds $rc "exit $rc: $(echo "$out" | grep -v journal | tr '\n' '|')"
	s=$(store FaceTime)
	echo "$s" >"$RUN/store-after-upgrade.json"
	echo "$s" | jq_ "'$idT' in d['controls'] and '$idI' not in d['controls'] and d.get('version')=='2' and '$(cid cam-imac brightness)' in d['controls']" | grep -q True
	row upgrade-imac-temperature-kept-iris-removed $? "store: $s"
	echo "$out" | grep -q "removed the saved value 88 of iris_relative: not a setting: a motion control" && echo "$out" | grep -q "white_balance_temperature is inactive now; its saved value 5547 waits for it"
	row upgrade-journal-says-only-what-is-known $? "$(echo "$out" | grep -E 'removed|inactive now' | tr '\n' '|')"
	echo "$out" | grep -q "saved while the control was inactive"
	[ $? != 0 ]
	row upgrade-journal-no-unmeasured-claim $? "no line says a value was saved while inactive"
	p=$(problems FaceTime)
	[ -z "$p" ]
	row upgrade-problems-cleared $? "problems: [$p]"
	out=$(CLI apply cam-imac 2>&1)
	echo "$out" | grep -q removed
	[ $? != 0 ]
	row upgrade-cleaned-only-once $? "second apply: $(echo "$out" | grep -v journal | tr '\n' '|')"
	# the A10's case: the person's 3000 kept and waiting, the sharpness at the default removed, no problem
	idT10=$(cid cam-a10 white_balance_temperature)
	replug 31 cam-a10 "EasyCamera"
	out=$(CLI apply cam-a10 2>&1)
	rc=$?
	s=$(store EasyCamera)
	echo "$s" >"$RUN/store-a10-after-upgrade.json"
	echo "$s" | jq_ "d['controls'].get('$idT10')=='3000' and 'sharpness' not in d['names'].values() and d.get('version')=='2'" | grep -q True && [ "$rc" = 0 ] && [ -z "$(problems EasyCamera)" ]
	row upgrade-a10-manual-temperature-kept-waiting $? "exit $rc; store: $s; problems [$(problems EasyCamera)]; $(echo "$out" | grep -E 'removed|inactive now' | tr '\n' '|')"
	out=$(CLI control cam-a10 white_balance_automatic 0 2>&1)
	[ "$(cval cam-a10 white_balance_temperature)" = 3000 ] && store EasyCamera | jq_ "d['controls'].get('$idT10')" | grep -qx 3000
	row upgrade-a10-temperature-applies-when-active-again $? "after automatic white balance off: temperature $(cval cam-a10 white_balance_temperature); $(echo "$out" | tr '\n' '|')"
}

row_refusal() {
	clear_all
	replug 30 cam-imac "FaceTime HD Camera"
	local idB rc1 p1 p3 rc
	idB=$(cid cam-imac brightness)
	CLI control cam-imac brightness 20
	sed -i 's/^ctrl brightness int -64 64 1 0 clamp$/ctrl brightness int -64 64 1 0 clamp refuse/' "$VCAM_ROOT/video30.cfg"
	replug 30 cam-imac "FaceTime HD Camera"
	CLI apply cam-imac >/dev/null 2>&1
	rc1=$?
	p1=$(problems "control-$idB")
	CLI apply cam-imac >/dev/null 2>&1
	CLI apply cam-imac >/dev/null 2>&1
	p3=$(problems "control-$idB")
	[ "$rc1" != 0 ] && [ "$(echo $p1 | wc -w)" = 1 ] && [ "$p1" = "$p3" ]
	row refusal-told-and-kept-once $? "exit $rc1; after one apply [$p1], after three [$p3]"
	sed -i 's/ clamp refuse$/ clamp/' "$VCAM_ROOT/video30.cfg"
	replug 30 cam-imac "FaceTime HD Camera"
	CLI apply cam-imac >/dev/null 2>&1
	rc=$?
	[ "$rc" = 0 ] && [ -z "$(problems "control-$idB")" ]
	row refusal-cleared-when-it-works $? "exit $rc, problems [$(problems "control-$idB")]"
}

row_flags() {
	clear_all
	replug 32 cam-flags "Virtual camera flags"
	local json got s
	json=$(CLI controls cam-flags)
	echo "$json" >"$RUN/flags-controls.json"
	for spec in brightness:setting contrast:read-only saturation:write-only hue:volatile gamma:action gain:setting sharpness:setting \
		backlight_compensation:setting rotate:setting whichminmax_ctrl:setting lut_ctrl:payload roi_ctrl:payload big_ctrl:not-editable \
		white_balance_automatic:setting white_balance_temperature:setting focus_absolute:setting focus_automatic_continuous:setting \
		norange_ctrl:no-range pan_relative:motion tilt_relative:motion focus_relative:motion zoom_relative:motion iris_relative:motion \
		zoom_continuous:motion pan_speed:motion tilt_speed:motion pan_reset:button; do
		got=$(echo "$json" | jq_ "[c.get('keep','(no keep field)') for c in d if c['name']=='${spec%%:*}'][0]")
		[ "$got" = "${spec#*:}" ]
		row "flags-rule-${spec%%:*}" $? "keep=$got (expected ${spec#*:})"
	done
	echo "$json" | jq_ "[c['name'] for c in d if c['name']=='disabled_ctrl']" | grep -q '\[\]'
	row flags-disabled-not-listed $? "V4L2_CTRL_FLAG_DISABLED: ignored by the application"
	CLI control cam-flags brightness 101
	s=$(store "Virtual camera flags")
	got=$(echo "$s" | jq_ "' '.join(sorted(d['names'].values()))")
	[ "$got" = "backlight_compensation brightness rotate sharpness whichminmax_ctrl" ]
	row flags-store-only-settings $? "saved: $got"
}

row_cluster() {
	# a governed control whose id is lower than its governing control's: the apply must set the governing one first
	clear_all
	replug 32 cam-flags "Virtual camera flags"
	local out rc v
	CLI control cam-flags focus_automatic_continuous 0
	CLI control cam-flags focus_absolute 100
	CLI mode cam-flags YUYV 640x480 30
	replug 32 cam-flags "Virtual camera flags"
	mark cluster 32
	out=$(CLI apply cam-flags 2>&1)
	rc=$?
	v=$(cval cam-flags focus_absolute)
	[ "$rc" = 0 ] && [ "$v" = 100 ] && [ -z "$(problems "Virtual_camera_flags")" ]
	row cluster-governing-control-first $? "exit $rc, focus_absolute $v, problems [$(problems Virtual_camera_flags)]; $(echo "$out" | tr '\n' '|')"
	after_mark cluster 32 | grep -v MARK | sed 's/^[^ ]* [0-9]* //' | tr '\n' '|' >"$RUN/cluster-order.txt"
	after_mark cluster 32 | awk '/S_CTRL rotate/{r=NR} /S_FMT/{if(!f)f=NR} END{exit !(r && f && r<f)}'
	row cluster-layout-control-before-the-mode $? "order: $(cat "$RUN/cluster-order.txt")"
}

row_a10() {
	clear_all
	replug 31 cam-a10 "EasyCamera"
	local json s
	json=$(CLI controls cam-a10)
	echo "$json" | jq_ "[(c['inactive'], c.get('keep')) for c in d if c['name']=='white_balance_temperature'][0]" | grep -q "(True, 'setting')"
	row a10-temperature-inactive-shown-as-reported $? "$(echo "$json" | jq_ "[(c['inactive'], c.get('keep'), c['value']) for c in d if c['name']=='white_balance_temperature'][0]")"
	echo "$json" | jq_ "[c.get('effectiveDefault') for c in d if c['name']=='sharpness'][0]" | grep -qx 100
	row a10-sharpness-default-in-range $? "sharpness default 120, maximum 100, effectiveDefault $(echo "$json" | jq_ "[c.get('effectiveDefault') for c in d if c['name']=='sharpness'][0]")"
	CLI reset cam-a10
	s=$(store EasyCamera)
	echo "$s" | jq_ "'sharpness' in d['names'].values()" | grep -q False
	row a10-reset-does-not-save-sharpness $? "after reset sharpness=$(cval cam-a10 sharpness); store: $s"
	replug 31 cam-a10 "EasyCamera"
	CLI apply cam-a10 >/dev/null 2>&1
	[ -z "$(problems EasyCamera)" ]
	row a10-apply-no-problem $? "problems [$(problems EasyCamera)]"
}

row_modes() {
	clear_all
	replug 33 cam-modes "Virtual camera modes"
	local out m s idB
	out=$(CLI best cam-modes 2>&1)
	echo "$out" | jq_ "'%s %d %d %g' % (d['mode']['format'], d['mode']['width'], d['mode']['height'], d['mode']['fps'])" 2>/dev/null | grep -qx "MJPG 2592 1944 15"
	row modes-best-is-largest-then-fastest $? "$(echo "$out" | tr -d '\n ' | cut -c1-200)"
	CLI apply cam-modes >/dev/null 2>&1
	m=$(modeof cam-modes)
	[ "$m" = "MJPG 2592 1944 15" ]
	row modes-unset-camera-starts-at-best $? "device after apply: $m (driver's first: YUYV 640 480 30)"
	replug 33 cam-modes "Virtual camera modes"
	m=$(KCM load current=cam-modes mode | grep '^mode')
	[ "$m" = "mode MJPG 2592 1944 15" ]
	row modes-page-first-values-best $? "page: $m"
	CLI mode cam-modes YUYV 1280x720 10
	replug 33 cam-modes "Virtual camera modes"
	CLI apply cam-modes >/dev/null 2>&1
	m=$(modeof cam-modes)
	[ "$m" = "YUYV 1280 720 10" ]
	row modes-saved-choice-kept $? "device after apply: $m"
	m=$(KCM load current=cam-modes mode | grep '^mode')
	[ "$m" = "mode YUYV 1280 720 10" ]
	row modes-page-shows-saved-choice $? "page: $m"
	clear_all
	replug 33 cam-modes "Virtual camera modes"
	CLI control cam-modes brightness 100
	replug 33 cam-modes "Virtual camera modes"
	CLI apply cam-modes >/dev/null 2>&1
	m=$(modeof cam-modes)
	[ "$m" = "MJPG 2592 1944 15" ] && [ "$(cval cam-modes brightness)" = 100 ]
	row modes-remembered-camera-without-mode-starts-at-best $? "mode $m, brightness $(cval cam-modes brightness), store $(store "Virtual camera modes")"
	clear_all
	replug 33 cam-modes "Virtual camera modes"
	idB=$(cid cam-modes brightness)
	KCM load current=cam-modes "set=$idB:90" save >/dev/null
	s=$(store "Virtual camera modes")
	echo "$s" | jq_ "'format' not in d and d['controls'].get('$idB')=='90'" | grep -q True
	row modes-page-apply-does-not-freeze-the-best-mode $? "store: $s"
	CLI mode cam-modes YUYV 640x480 30
	out=$(KCM load current=cam-modes defaults mode save)
	s=$(store "Virtual camera modes")
	echo "$out" | grep -qx "mode MJPG 2592 1944 15" && echo "$s" | jq_ "'format' not in d" | grep -q True
	row modes-page-defaults-best-mode-and-forget-saved $? "$(echo "$out" | grep '^mode'); store: $s"
}

row_page() {
	clear_all
	replug 31 cam-a10 "EasyCamera"
	local idW out
	idW=$(cid cam-a10 white_balance_automatic)
	out=$(KCM load current=cam-a10 controls "set=$idW:0" controls)
	echo "$out" | grep '^controls' | python3 -c "
import json,sys
lists=[json.loads(l.split(' ',1)[1]) for l in sys.stdin]
t=[[c['inactive'] for c in l if c['name']=='white_balance_temperature'][0] for l in lists]
print(t); sys.exit(0 if t==[True, False] else 1)" >"$RUN/page-follow.txt"
	row page-follows-a-governing-control $? "temperature inactive before and after automatic white balance off: $(cat "$RUN/page-follow.txt")"
	replug 32 cam-flags "Virtual camera flags"
	out=$(KCM load current=cam-flags controls | grep '^controls')
	echo "$out" | cut -d' ' -f2- | python3 -c "
import json,sys
d={c['name']:c['note'] for c in json.load(sys.stdin)}
want={'pan_relative':'moves the camera','hue':'changes this value by itself','norange_ctrl':'no range','gain':'Another program is using this control','white_balance_temperature':'not using this control now'}
bad=[k for k,v in want.items() if v not in d.get(k,'')]
print(bad or 'all notes'); sys.exit(1 if bad else 0)" >"$RUN/page-notes.txt"
	row page-says-why-a-control-is-not-kept $? "$(cat "$RUN/page-notes.txt")"
	LANGUAGE=de LANG=de_DE.UTF-8 LC_ALL=de_DE.UTF-8 KCM load current=cam-flags controls | grep '^controls' | cut -d' ' -f2- | python3 -c "
import json,sys
d={c['name']:c['note'] for c in json.load(sys.stdin)}
print(d.get('hue','')); sys.exit(0 if d.get('hue') and 'changes' not in d['hue'] else 1)" >"$RUN/page-notes-de.txt"
	row page-notes-in-german $? "hue: $(cat "$RUN/page-notes-de.txt")"
	replug 35 cam-held "Virtual camera held"
	out=$(KCM load current=cam-held setmode=YUYV:320:240:30 error | grep '^error')
	echo "$out" | grep -q "Another program is using"
	row page-shows-a-refused-mode $? "$out"
}

row_vaio() {
	clear_all
	replug 34 cam-vaio "Integrated Camera"
	local m
	m=$(KM_TABLE=/rig/machines/known-machines-vaio-caveat.json KM_SYSFS=$RUN/sys-vaio SPARKY_STEREO_CAMERA_SYSFS=$RUN/sys-vaio CLI best cam-vaio)
	echo "$m" | jq_ "'%s %d %d %g %s %s' % (d['mode']['format'], d['mode']['width'], d['mode']['height'], d['mode']['fps'], d['usb'], ','.join(d['allowedFormats']))" 2>/dev/null | grep -qx "MJPG 1280 720 30 0bda:5722 MJPG"
	row vaio-caveat-wins $? "$(echo "$m" | tr -d '\n ' | cut -c1-200)"
	m=$(KM_TABLE=/hw/share/known-machines.json KM_SYSFS=$RUN/sys-vaio SPARKY_STEREO_CAMERA_SYSFS=$RUN/sys-vaio CLI best cam-vaio)
	echo "$m" | jq_ "'%s %d %d' % (d['mode']['format'], d['mode']['width'], d['mode']['height'])" 2>/dev/null | grep -qx "YUYV 1600 1200"
	row vaio-published-table-has-no-caveat $? "$(echo "$m" | tr -d '\n ' | cut -c1-200)"
	m=$(KM_TABLE=/rig/machines/known-machines-vaio-caveat.json KM_SYSFS=$RUN/sys-other SPARKY_STEREO_CAMERA_SYSFS=$RUN/sys-vaio CLI best cam-vaio)
	echo "$m" | jq_ "'%s %d %d' % (d['mode']['format'], d['mode']['width'], d['mode']['height'])" 2>/dev/null | grep -qx "YUYV 1600 1200"
	row vaio-caveat-only-on-that-machine $? "$(echo "$m" | tr -d '\n ' | cut -c1-200)"
	KM_TABLE=/rig/machines/known-machines-vaio-caveat.json KM_SYSFS=$RUN/sys-vaio SPARKY_STEREO_CAMERA_SYSFS=$RUN/sys-vaio CLI apply cam-vaio >/dev/null 2>&1
	m=$(modeof cam-vaio)
	[ "$m" = "MJPG 1280 720 30" ]
	row vaio-apply-takes-the-caveat-mode $? "device: $m"
}

row_watch() {
	clear_all
	replug 33 cam-modes "Virtual camera modes"
	CLI mode cam-modes YUYV 640x480 30 >/dev/null
	rm -f "$STORE"
	LD_PRELOAD=$SHIM sparky-stereo-camera watch >"$RUN/watch.log" 2>&1 &
	local pid=$! m
	waitfor 20 grep -q "camera cam-modes:.*saved settings applied" "$RUN/watch.log"
	unplug 33 cam-modes
	local before
	before=$(grep -c "camera cam-modes:.*saved settings applied" "$RUN/watch.log")
	plug 33 cam-modes "Virtual camera modes"
	waitfor 20 sh -c "[ \$(grep -c 'camera cam-modes:.*saved settings applied' '$RUN/watch.log') -gt $before ]"
	m=$(modeof cam-modes)
	kill "$pid" 2>/dev/null
	wait "$pid" 2>/dev/null
	[ "$m" = "MJPG 2592 1944 15" ]
	row watch-plugged-camera-starts-at-best $? "after plug-in: $m; $(grep cam-modes "$RUN/watch.log" | tail -2 | tr '\n' '|')"
}

set_by() { # set_by MARK PROCESS: the last mode PROCESS set on video33 after MARK ("MJPG 2592x1944"), empty when none yet
	after_mark "$1" 33 | grep "^$2 [0-9]* S_FMT" | tail -1 | cut -d' ' -f4,5
}
who_gets() { # who_gets LABEL WANT: what a Qt program and a PipeWire program negotiate with the camera now, against the camera's mode
	local want=$2 q p pid
	mark "qt-$1" 33
	LD_PRELOAD=$SHIM "$RUN/probes/qt-probe" /dev/video33 >"$RUN/qt-probe-$1.txt" 2>&1 &
	pid=$!
	until [ -n "$(set_by "qt-$1" qt-probe)" ] || ! kill -0 "$pid" 2>/dev/null; do sleep 0.2; done
	wait "$pid" 2>/dev/null
	q=$(set_by "qt-$1" qt-probe)
	if [ "$q" = "$want" ]; then row "who-qt-program-$1" 0 "Qt set $q"; else gap "who-qt-program-$1" "Qt Multimedia set [$q]; the camera's $1 mode is [$want] (Qt's QPlatformCamera::findBestCameraFormat; probe: $(grep -v '^listed' "$RUN/qt-probe-$1.txt" | tr '\n' '|'))"; fi
	mark "pw-$1" 33
	timeout 20 gst-launch-1.0 -q pipewiresrc target-object=cam-modes stream-properties="props,media.type=Video,media.category=Capture,media.role=Camera" num-buffers=1 ! fakesink >"$RUN/gst-$1.txt" 2>&1
	p=$(set_by "pw-$1" pipewire)
	if [ "$p" = "$want" ]; then row "who-pipewire-program-$1" 0 "PipeWire set $p"; else gap "who-pipewire-program-$1" "PipeWire's V4L2 source set [$p] for a client with no preference of its own (GStreamer pipewiresrc); the camera's $1 mode is [$want] (spa_v4l2_enum_format offers the driver's order)"; fi
}

row_who() {
	clear_all
	replug 33 cam-modes "Virtual camera modes"
	CLI apply cam-modes >/dev/null 2>&1
	who_gets best "MJPG 2592x1944"
	CLI mode cam-modes YUYV 1280x720 10
	replug 33 cam-modes "Virtual camera modes"
	CLI apply cam-modes >/dev/null 2>&1
	who_gets saved "YUYV 1280x720"
}

row_a10manual() {
	# 0.1.3's own rule on the A10's case: a manual temperature set while the control was active is kept, waits under automatic
	# white balance without a problem, and is set again as soon as automatic white balance is off (command and page)
	clear_all
	replug 31 cam-a10 "EasyCamera"
	local idT idW s out rc
	idT=$(cid cam-a10 white_balance_temperature)
	idW=$(cid cam-a10 white_balance_automatic)
	CLI control cam-a10 white_balance_automatic 0
	CLI control cam-a10 white_balance_temperature 3000
	CLI control cam-a10 white_balance_automatic 1
	s=$(store EasyCamera)
	echo "$s" | jq_ "d['controls'].get('$idT')=='3000'" | grep -q True
	row a10-manual-temperature-saved-while-active-is-kept $? "store: $s"
	replug 31 cam-a10 "EasyCamera"
	out=$(CLI apply cam-a10 2>&1)
	rc=$?
	[ "$rc" = 0 ] && [ -z "$(problems EasyCamera)" ] && echo "$out" | grep -q "white_balance_temperature is inactive now; its saved value 3000 waits for it"
	row a10-manual-temperature-waits-without-a-problem $? "exit $rc; $(echo "$out" | grep -v journal | tr '\n' '|') problems [$(problems EasyCamera)]"
	CLI control cam-a10 white_balance_automatic 0 >"$RUN/a10-active-again.txt" 2>&1
	[ "$(cval cam-a10 white_balance_temperature)" = 3000 ]
	row a10-manual-temperature-applies-when-active-again $? "temperature after automatic off: $(cval cam-a10 white_balance_temperature); $(tr '\n' '|' <"$RUN/a10-active-again.txt")"
	CLI control cam-a10 white_balance_automatic 1 >/dev/null 2>&1
	replug 31 cam-a10 "EasyCamera"
	KCM load current=cam-a10 "set=$idW:0" controls | grep '^controls' | cut -d' ' -f2- | python3 -c "
import json,sys
t={c['name']:c for c in json.load(sys.stdin)}['white_balance_temperature']
print('inactive', t['inactive'], 'value', t['value']); sys.exit(0 if (not t['inactive'] and t['value']==3000) else 1)" >"$RUN/page-a10-active-again.txt"
	row page-a10-temperature-applies-when-active-again $? "$(cat "$RUN/page-a10-active-again.txt")"
}

row_sentence() {
	clear_all
	replug 33 cam-modes "Virtual camera modes"
	local en pt
	en=$(QT_QUICK_BACKEND=software KCM load followers "grab=$RUN/page-en.png" | grep -E '^(followers|grab)' | tr '\n' '|')
	echo "$en" | grep -q "follow this default camera and start it at the mode set for it below" && echo "$en" | grep -q "grab .* saved"
	row sentence-on-the-page-english $? "$en"
	pt=$(LANGUAGE=pt_BR LANG=pt_BR.UTF-8 LC_ALL=pt_BR.UTF-8 QT_QUICK_BACKEND=software KCM load followers "grab=$RUN/page-pt_BR.png" | grep -E '^(followers|grab)' | tr '\n' '|')
	echo "$pt" | grep -q "seguem esta câmera padrão e a iniciam no modo definido para ela abaixo" && echo "$pt" | grep -q "grab .* saved"
	row sentence-on-the-page-portuguese $? "$pt"
}

row_notfound() {
	# every verb that takes a NAME, for a camera that is not there: said, never answered
	clear_all
	local cmd out rc bad="" took start
	for cmd in "formats cam-absent" "best cam-absent" "mode cam-absent" "controls cam-absent" "control cam-absent brightness" "reset cam-absent" \
		"save cam-absent" "packing cam-absent mono" "apply cam-absent" "default cam-absent"; do
		start=$(date +%s%N)
		# shellcheck disable=SC2086
		out=$(CLI $cmd 2>&1)
		rc=$?
		took=$((($(date +%s%N) - start) / 1000000))
		if [ "$rc" = 0 ] || ! echo "$out" | grep -q "No camera called cam-absent is present."; then bad="$bad [$cmd: exit $rc: $(echo "$out" | head -c 80)]"; fi
		echo "$cmd: exit $rc after $took ms: $out" >>"$RUN/notfound.txt"
	done
	[ -z "$bad" ]
	row notfound-every-verb-says-so $? "${bad:-10 verbs exit non-zero with the sentence; times in notfound.txt}"
}

row_restart() {
	# the camera's node is made again while a command asks for it: the command waits for PipeWire's answer instead of saying nothing
	clear_all
	replug 33 cam-modes "Virtual camera modes"
	unplug 33 cam-modes
	# a pw-dump in front of the real one for this row only, so the node comes back only after the command has asked PipeWire once
	mkdir -p "$RUN/bin-restart"
	printf '#!/bin/sh\necho "$$" >>"%s/pw-dump-calls.log"\nexec /usr/bin/pw-dump "$@"\n' "$RUN" >"$RUN/bin-restart/pw-dump"
	chmod +x "$RUN/bin-restart/pw-dump"
	rm -f "$RUN/pw-dump-calls.log"
	(PATH=$RUN/bin-restart:$PATH CLI formats cam-modes >"$RUN/restart-formats.json" 2>"$RUN/restart-formats.err"; echo $? >"$RUN/restart-formats.rc") &
	local pid=$! rc n
	waitfor 20 test -s "$RUN/pw-dump-calls.log"
	plug 33 cam-modes "Virtual camera modes"
	wait "$pid"
	echo "pw-dump calls by the command: $(wc -l <"$RUN/pw-dump-calls.log")" >>"$RUN/restart-formats.err"
	rc=$(cat "$RUN/restart-formats.rc")
	n=$(python3 -c "import json,sys; print(sum(len(f['sizes']) for f in json.load(open(sys.argv[1]))))" "$RUN/restart-formats.json" 2>/dev/null)
	[ "$rc" = 0 ] && [ "$n" = 7 ]
	row restart-command-waits-for-the-node $? "exit $rc, $n sizes; $(head -c 120 "$RUN/restart-formats.err")"
}

row_gone() {
	# PipeWire lists the camera, its device opens and does not answer (going away or still starting): said, never an empty answer
	clear_all
	replug 33 cam-modes "Virtual camera modes"
	touch "$VCAM_ROOT/video33.gone"
	local v out rc bad=""
	for v in formats mode controls best; do
		out=$(CLI "$v" cam-modes 2>&1)
		rc=$?
		echo "$v: exit $rc: $out" >>"$RUN/gone.txt"
		if [ "$rc" = 0 ] || ! echo "$out" | grep -q "is not connected any more"; then bad="$bad [$v: exit $rc: $(echo "$out" | tr '\n' ' ' | head -c 80)]"; fi
	done
	rm -f "$VCAM_ROOT/video33.gone"
	out=$(CLI formats cam-modes 2>&1)
	rc=$?
	[ -z "$bad" ] && [ "$rc" = 0 ]
	row gone-device-said-not-answered-empty $? "${bad:-formats, mode, controls and best exit non-zero with the sentence}; answering again: exit $rc"
}

row_retry() {
	# the unit meets a camera whose device does not answer yet: it tries again at its next pass, and applies when it answers
	clear_all
	unplug 33 cam-modes
	touch "$VCAM_ROOT/video33.gone"
	plug 33 cam-modes "Virtual camera modes"
	LD_PRELOAD=$SHIM sparky-stereo-camera watch >"$RUN/retry-watch.log" 2>&1 &
	local pid=$! m
	waitfor 20 grep -q "camera cam-modes:" "$RUN/retry-watch.log"
	rm -f "$VCAM_ROOT/video33.gone"
	waitfor 20 sh -c "LD_PRELOAD=$SHIM sparky-stereo-camera mode cam-modes 2>/dev/null | grep -q '\"width\": 2592'"
	m=$(modeof cam-modes)
	kill "$pid" 2>/dev/null
	wait "$pid" 2>/dev/null
	[ "$m" = "MJPG 2592 1944 15" ]
	row retry-unit-applies-once-the-device-answers $? "mode $m; $(grep cam-modes "$RUN/retry-watch.log" | tr '\n' '|' | head -c 300)"
}

# Row 682: the mode each kind of program gets from a camera whose mode the session set, against what the program asked.
# One fresh state per program (the unit's apply after a plug-in), then the program, then the mode the camera holds.
# QT_PRELOAD (a library preloaded into the Qt programs) and PROBE_SPA_DIR (PipeWire's plugin folder) try a route.
session_state() { # session_state never|yuyv720|mjpg720: what the unit leaves on video33 at plug-in
	clear_all
	CLI default cam-modes >/dev/null 2>&1
	replug 33 cam-modes "Virtual camera modes"
	case $1 in
	yuyv720) CLI mode cam-modes YUYV 1280x720 10 >/dev/null 2>&1 ;;
	mjpg720) CLI mode cam-modes MJPG 1280x720 30 >/dev/null 2>&1 ;;
	esac
	[ "$1" = never ] || replug 33 cam-modes "Virtual camera modes"
	CLI apply cam-modes >/dev/null 2>&1
}
QTPRE() { env LD_PRELOAD="$SHIM${QT_PRELOAD:+ $QT_PRELOAD}" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$@"; }
PWSRC="pipewiresrc target-object=cam-modes num-buffers=1"
PWPROPS="props,media.type=Video,media.category=Capture,media.role=Camera"
ask_run() { # ask_run KIND: the program of that kind, asking for no mode unless its name says own
	case $1 in
	qt-probe) QTPRE "$RUN/probes/qt-probe" /dev/video33 ;;
	qt-own) QTPRE "$RUN/probes/qt-probe" /dev/video33 YUYV:640x480 ;;
	qt-declarative-camera) QTPRE timeout 12 /usr/lib/x86_64-linux-gnu/qt6/examples/multimedia/declarative-camera/declarative-camera ;;
	qrca) QTPRE timeout 12 qrca ;;
	kamoso) env -u QT_QUICK_BACKEND QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 timeout 20 xvfb-run -a -s "-screen 0 1280x800x24" kamoso ;;
	gst-pipewiresrc) gst-launch-1.0 -q $PWSRC stream-properties="$PWPROPS" ! fakesink ;;
	gst-pipewiresrc-raw) gst-launch-1.0 -q $PWSRC stream-properties="$PWPROPS" ! video/x-raw ! fakesink ;;
	gst-pipewiresrc-own) gst-launch-1.0 -q $PWSRC stream-properties="$PWPROPS" ! "video/x-raw,format=YUY2,width=640,height=480,framerate=30/1" ! fakesink ;;
	gst-pipewiresrc-rawjpeg) gst-launch-1.0 -q $PWSRC stream-properties="$PWPROPS" ! "video/x-raw;image/jpeg" ! fakesink ;;
	gst-pipewiresrc-jpegraw) gst-launch-1.0 -q $PWSRC stream-properties="$PWPROPS" ! "image/jpeg;video/x-raw" ! fakesink ;;
	portal) python3 -I /rig/portal/portal-client.py cam-modes ;;
	portal-raw) python3 -I /rig/portal/portal-client.py cam-modes video/x-raw ;;
	v4l2-ctl) env LD_PRELOAD="$SHIM" v4l2-ctl -d /dev/video33 --get-fmt-video --get-parm ;;
	ffmpeg) env LD_PRELOAD="$SHIM" ffmpeg -hide_banner -nostdin -f v4l2 -i /dev/video33 -frames:v 1 -f null - ;;
	gst-v4l2src) env LD_PRELOAD="$SHIM" gst-launch-1.0 -q v4l2src device=/dev/video33 num-buffers=1 ! fakesink ;;
	esac
}
ask_one() { # ask_one KIND STATE ASKED: PASS when the camera ends at the session's mode (asked none) or at the program's own
	local kind=$1 state=$2 asked=$3 session got rc lines want s=GAP
	session_state "$state"
	session=$(modeof cam-modes)
	mark "$kind-$state" 33
	timeout 40 bash -c "$(declare -f ask_run QTPRE); RUN='$RUN' SHIM='$SHIM' QT_PRELOAD='${QT_PRELOAD:-}' PWSRC='$PWSRC' PWPROPS='$PWPROPS' ask_run $kind" >"$RUN/ask-$kind-$state.txt" 2>&1
	rc=$?
	got=$(modeof cam-modes)
	lines=$(after_mark "$kind-$state" 33 | grep -E 'S_FMT|S_PARM' | sed 's/^\([^ ]*\) [0-9]* /\1 /' | tr '\n' ';')
	want=$session
	[ "$asked" = none ] || want=$asked
	[ "$got" = "$want" ] && s=PASS
	printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$kind" "$state" "$session" "$asked" "$got" "$rc" "${lines:-nothing set}" >>"$RUN/asked.tsv"
	echo "$s ask-$kind-$state: session [$session] asked [$asked] got [$got] exit $rc; set: ${lines:-nothing}" | tee -a "$ROWS"
}
start_portal() { # xdg-desktop-portal on the rig's bus, with a stand-in Access backend (its Camera portal needs one)
	[ -f "$RUN/portal.pid" ] && return 0
	mkdir -p "$RUN/portal-dir"
	printf '[portal]\nDBusName=org.freedesktop.impl.portal.desktop.rig\nInterfaces=org.freedesktop.impl.portal.Access;\n' >"$RUN/portal-dir/rig.portal"
	printf '[preferred]\ndefault=rig\n' >"$RUN/portal-dir/portals.conf"
	python3 -I /rig/portal/access-standin.py >"$RUN/access-standin.log" 2>&1 &
	echo $! >>"$RUN/pids"
	waitfor 10 grep -q owns "$RUN/access-standin.log" || echo "access stand-in did not start" | tee -a "$ROWS"
	env XDG_DESKTOP_PORTAL_DIR="$RUN/portal-dir" XDG_DESKTOP_PORTAL_TEST_APP_INFO_KIND=host \
		XDG_DESKTOP_PORTAL_TEST_HOST_APPID=org.sparkystereo.rig.PortalClient \
		/usr/libexec/xdg-desktop-portal --replace --verbose >"$RUN/xdg-desktop-portal.log" 2>&1 &
	echo $! >>"$RUN/pids"
	echo $! >"$RUN/portal.pid"
	waitfor 15 sh -c 'gdbus introspect --session --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop | grep -q org.freedesktop.portal.Camera' ||
		echo "the Camera portal is not exported" | tee -a "$ROWS"
}
row_asked() {
	start_portal
	printf 'kind\tstate\tsession mode\tasked\tgot\texit\tset on the camera, by process\n' >"$RUN/asked.tsv"
	local k st
	for st in never yuyv720 mjpg720; do
		for k in ${ASK_KINDS:-qt-probe qt-declarative-camera qrca kamoso gst-pipewiresrc gst-pipewiresrc-raw portal portal-raw ffmpeg gst-v4l2src}; do
			ask_one "$k" "$st" none
		done
		ask_one qt-own "$st" "YUYV 640 480 30"
		ask_one gst-pipewiresrc-own "$st" "YUYV 640 480 30"
	done
}
node_state() { # node_state NAME: the node's info.state (running, idle, suspended, error, creating)
	pw-dump 2>/dev/null | python3 -c "
import json,sys
for o in json.load(sys.stdin):
    i=o.get('info') or {}
    if (i.get('props') or {}).get('node.name')=='$1': print(i.get('state'))"
}
row_left() { # what one program's own mode leaves for the next program that asks none, and the unit's apply in between
	local m1 m2 m3 m4
	session_state never
	ask_run_here() { bash -c "$(declare -f ask_run QTPRE); RUN='$RUN' SHIM='$SHIM' QT_PRELOAD='${QT_PRELOAD:-}' PWSRC='$PWSRC' PWPROPS='$PWPROPS' ask_run $1" >>"$RUN/left.txt" 2>&1; }
	ask_run_here gst-pipewiresrc-own
	m1=$(modeof cam-modes)
	# the signal a unit can take for "the camera was released": the node's state after its last client left
	local t0 t1
	t0=$(date +%s%N)
	local i=0
	while [ "$(node_state cam-modes)" != suspended ] && [ $i -lt 75 ]; do sleep 0.2; i=$((i + 1)); done
	t1=$(date +%s%N)
	echo "RELEASE node cam-modes: $(node_state cam-modes) $(((t1 - t0) / 1000000)) ms after the client's end" | tee -a "$ROWS"
	ask_run_here qt-probe
	m2=$(modeof cam-modes)
	ask_run_here gst-pipewiresrc-own
	ask_run_here gst-pipewiresrc
	m3=$(modeof cam-modes)
	ask_run_here gst-pipewiresrc-own
	CLI apply cam-modes >/dev/null 2>&1
	ask_run_here qt-probe
	m4=$(modeof cam-modes)
	echo "LEFT session [MJPG 2592 1944 15]; after a program's own YUYV 640x480: [$m1]; then Qt asking none: [$m2]; then PipeWire asking none: [$m3]; own again, the unit's apply, then Qt asking none: [$m4]" | tee -a "$ROWS"
}
row_released() { # 0.1.4 (row 682): the unit puts the session's mode back once the last program let go of the camera
	session_state never
	LD_PRELOAD=$SHIM sparky-stereo-camera watch >"$RUN/released-watch.log" 2>&1 &
	local pid=$! m1 m2 awake=0 t0 t1
	waitfor 20 grep -q "camera cam-modes:.*saved settings applied" "$RUN/released-watch.log"
	mark released 33
	t0=$(date +%s%N)
	gst-launch-1.0 -q $PWSRC stream-properties="$PWPROPS" ! "video/x-raw,format=YUY2,width=640,height=480,framerate=30/1" ! fakesink >"$RUN/released-own.txt" 2>&1
	m1=$(modeof cam-modes)
	# how long the node stays awake after the program ended: the watch's two-second pass must see it awake once
	while [ "$(node_state cam-modes)" != suspended ] && [ $awake -lt 100 ]; do sleep 0.1; awake=$((awake + 1)); done
	t1=$(date +%s%N)
	waitfor 10 grep -q "camera cam-modes: released" "$RUN/released-watch.log"
	m2=$(modeof cam-modes)
	kill "$pid" 2>/dev/null
	wait "$pid" 2>/dev/null
	[ "$m2" = "MJPG 2592 1944 15" ]
	row released-session-mode-back $? "after a program's own YUYV 640x480: [$m1]; node suspended $(((t1 - t0) / 1000000)) ms after the program started; then [$m2]; watch: $(grep 'cam-modes: released' "$RUN/released-watch.log" | tr '\n' '|')"
	# the control: no program, so nothing to put back and nothing set
	mark released-none 33
	LD_PRELOAD=$SHIM sparky-stereo-camera watch >"$RUN/released-watch2.log" 2>&1 &
	pid=$!
	sleep 6
	kill "$pid" 2>/dev/null
	wait "$pid" 2>/dev/null
	! grep -q "released" "$RUN/released-watch2.log" && [ -z "$(after_mark released-none 33 | grep 'S_FMT')" ]
	row released-nothing-without-a-program $? "watch lines: $(grep -c released "$RUN/released-watch2.log"); S_FMT after the mark: $(after_mark released-none 33 | grep -c 'S_FMT')"
}
inuse_one() { # inuse_one LABEL WANT KIND: the page's line while a program of that kind holds the camera
	local label=$1 want=$2 kind=$3 pid out
	case $kind in
	pw-none) gst-launch-1.0 -q pipewiresrc target-object=cam-modes stream-properties="$PWPROPS" num-buffers=400 ! fakesink >"$RUN/inuse-$label.txt" 2>&1 & ;;
	pw-own) gst-launch-1.0 -q pipewiresrc target-object=cam-modes stream-properties="$PWPROPS" num-buffers=400 ! "video/x-raw,format=YUY2,width=640,height=480,framerate=30/1" ! fakesink >"$RUN/inuse-$label.txt" 2>&1 & ;;
	pw-raw) gst-launch-1.0 -q pipewiresrc target-object=cam-modes stream-properties="$PWPROPS" num-buffers=400 ! video/x-raw ! fakesink >"$RUN/inuse-$label.txt" 2>&1 & ;;
	qt-own) QT_PROBE_HOLD_MS=12000 QTPRE "$RUN/probes/qt-probe" /dev/video33 YUYV:640x480 >"$RUN/inuse-$label.txt" 2>&1 & ;;
	esac
	pid=$!
	sleep 3
	out=$(KCM uses inuse 2>/dev/null)
	kill "$pid" 2>/dev/null
	pkill -f "$RUN/probes/qt-probe" 2>/dev/null
	wait "$pid" 2>/dev/null
	sleep 1
	echo "$out" >"$RUN/inuse-$label.out"
	echo "$out" | grep '^inuse' | grep -qF -- "$want"
	row "inuse-$label" $? "$(echo "$out" | grep '^inuse' | cut -c1-400)"
}
row_inuse() { # 0.1.4 (row 682): the page's line for a camera in use, its mode, and why it is not the camera's mode
	session_state never
	inuse_one none "is in use by gst-launch-1.0 at Motion-JPEG 2592×1944 at 15 frames a second." pw-none
	session_state yuyv720
	inuse_one own "not at the mode set for it, YUYV 1280×720 at 10 frames a second: the program asked for a mode of its own." pw-own
	session_state never
	inuse_one raw "the program takes only uncompressed video." pw-raw
	session_state never
	inuse_one direct "the program opened the camera itself and set this mode." qt-own
	session_state never
	out=$(KCM uses inuse 2>/dev/null)
	echo "$out" | grep -q '^inuse \[\]'
	row inuse-nothing-when-free $? "$(echo "$out" | grep '^inuse')"
	session_state never
	QT_PROBE_HOLD_MS=12000 QTPRE "$RUN/probes/qt-probe" /dev/video33 YUYV:640x480 >/dev/null 2>&1 &
	local pid=$!
	sleep 3
	out=$(LANGUAGE=de LANG=de_DE.UTF-8 LC_ALL=de_DE.UTF-8 KCM inuse 2>/dev/null)
	kill "$pid" 2>/dev/null
	pkill -f "$RUN/probes/qt-probe" 2>/dev/null
	wait "$pid" 2>/dev/null
	echo "$out" | grep -q "selbst geöffnet"
	row inuse-in-german $? "$(echo "$out" | grep '^inuse' | cut -c1-300)"
}
row_kamoso_picture() { # 0.1.4 era (row 682): Kamoso, never set, gets the session's compressed mode and shows its picture
	session_state never
	local session got streamed distinct pid
	session=$(modeof cam-modes)
	mark kamoso-picture 33
	Xvfb :77 -screen 0 1280x800x24 >"$RUN/xvfb-77.log" 2>&1 &
	local xpid=$!
	sleep 1
	# KAMOSO_GST_DEBUG (the row's environment): GStreamer's debug categories for Kamoso, into kamoso-gst.log
	env -u QT_QUICK_BACKEND DISPLAY=:77 QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 ${KAMOSO_GST_DEBUG:+GST_DEBUG=$KAMOSO_GST_DEBUG GST_DEBUG_FILE=$RUN/kamoso-gst.log GST_DEBUG_NO_COLOR=1} \
		timeout 40 kamoso >"$RUN/kamoso-picture.txt" 2>&1 &
	pid=$!
	waitfor 30 sh -c "sed -n '/^MARK kamoso-picture\$/,\$p' '$VCAM_ROOT/video33.log' | grep -q STREAMON" || true
	sleep 8
	ffmpeg -loglevel error -f x11grab -video_size 1280x800 -i :77 -frames:v 1 -y "$RUN/kamoso-picture.png" 2>>"$RUN/kamoso-picture.txt"
	kill "$pid" "$xpid" 2>/dev/null
	wait "$pid" "$xpid" 2>/dev/null
	got=$(modeof cam-modes)
	streamed=$(after_mark kamoso-picture 33 | grep STREAMON | head -1 | cut -d' ' -f4-)
	# a picture, not an empty viewfinder: the number of grey levels in the window, and the frame's own palette (testsrc2's colour bars)
	distinct=$(ffmpeg -loglevel error -i "$RUN/kamoso-picture.png" -f rawvideo -pix_fmt gray - 2>/dev/null | python3 -c "import sys; d=sys.stdin.buffer.read(); print(len(set(d)))")
	[ "$streamed" = "MJPG 2592x1944 15" ] && [ "${distinct:-0}" -gt 64 ]
	row kamoso-session-mode-and-picture $? "session [$session]; streamed [$streamed]; camera after [$got]; grey levels in the window: $distinct (kamoso-picture.png); kamoso: $(grep -c -i critical "$RUN/kamoso-picture.txt") critical lines"
}
browser_one() { # browser_one STATE: the Stereo Browser asks for a camera with no constraint (getUserMedia({video: true}))
	local st=$1 session got set prof=$RUN/browser-profile-$1
	session_state "$st"
	session=$(modeof cam-modes)
	mkdir -p "$prof"
	# no permission prompt, the camera through PipeWire and the Camera portal, the page's dump() on standard output
	printf 'user_pref("media.navigator.permission.disabled", true);\nuser_pref("media.webrtc.camera.allow-pipewire", true);\nuser_pref("browser.dom.window.dump.enabled", true);\nuser_pref("browser.shell.checkDefaultBrowser", false);\n' >"$prof/user.js"
	cat >"$RUN/gum.html" <<'HTML'
<!DOCTYPE html><title>gum</title><script>
navigator.mediaDevices.getUserMedia({video: true}).then(s => {
  const t = s.getVideoTracks()[0];
  dump("GUM OK " + t.label + " " + JSON.stringify(t.getSettings()) + "\n");
}).catch(e => dump("GUM ERR " + e.name + " " + e.message + "\n"));
</script>
HTML
	mark "browser-$st" 33
	timeout 45 sparky-stereo-browser --headless --no-remote --profile "$prof" "file://$RUN/gum.html" >"$RUN/browser-$st.txt" 2>&1 &
	local pid=$!
	waitfor 40 grep -q "^GUM " "$RUN/browser-$st.txt" || true
	sleep 3
	kill "$pid" 2>/dev/null
	wait "$pid" 2>/dev/null
	got=$(modeof cam-modes)
	set=$(after_mark "browser-$st" 33 | grep -E 'S_FMT|STREAMON' | sed 's/^\([^ ]*\) [0-9]* /\1 /' | tr '\n' ';')
	printf 'browser\t%s\t%s\tnone\t%s\t-\t%s\n' "$st" "$session" "$got" "${set:-nothing set}" >>"$RUN/asked.tsv"
	if [ "$got" = "$session" ] && grep -q '^GUM OK Virtual camera modes' "$RUN/browser-$st.txt"; then s=PASS; else s=GAP; fi
	echo "$s ask-browser-$st: session [$session] got [$got]; set: ${set:-nothing}; page: $(grep '^GUM' "$RUN/browser-$st.txt" | head -1 | cut -c1-200)" | tee -a "$ROWS"
}
row_browser() {
	start_portal
	[ -f "$RUN/asked.tsv" ] || printf 'kind\tstate\tsession mode\tasked\tgot\texit\tset on the camera, by process\n' >"$RUN/asked.tsv"
	# the browser takes the first camera it lists, not the session's default: the other cameras go for these rows
	unplug 30 cam-imac; unplug 31 cam-a10; unplug 32 cam-flags; unplug 34 cam-vaio; unplug 35 cam-held
	for st in never yuyv720 mjpg720; do browser_one "$st"; done
	plug 30 cam-imac "FaceTime HD Camera"; plug 31 cam-a10 "EasyCamera"; plug 32 cam-flags "Virtual camera flags"
	plug 34 cam-vaio "Integrated Camera"; plug 35 cam-held "Virtual camera held"
}
row_qt_unlisted() { # Qt +stereo3d21 (row 682): a held mode in a format Qt does not take keeps Qt's own choice, and the page says so
	clear_all
	CLI default cam-h264 >/dev/null 2>&1
	replug 36 cam-h264 "Virtual camera H264"
	CLI apply cam-h264 >/dev/null 2>&1
	local session got pid out
	session=$(CLI mode cam-h264 | jq_ "'%s %d %d %g' % (d['format'], d['width'], d['height'], d['fps'])")
	QT_PROBE_HOLD_MS=12000 QTPRE "$RUN/probes/qt-probe" /dev/video36 >"$RUN/qt-unlisted.txt" 2>&1 &
	pid=$!
	sleep 4
	out=$(KCM uses inuse 2>/dev/null)
	got=$(CLI mode cam-h264 | jq_ "'%s %d %d %g' % (d['format'], d['width'], d['height'], d['fps'])")
	kill "$pid" 2>/dev/null
	pkill -f "$RUN/probes/qt-probe" 2>/dev/null
	wait "$pid" 2>/dev/null
	echo "$out" >"$RUN/qt-unlisted.out"
	[ "$session" = "H264 3840 2160 30" ] && [ "$got" = "MJPG 1920 1080 30" ] && echo "$out" | grep '^inuse' | grep -q "opened the camera itself"
	row qt-unlisted-held-mode-said $? "session [$session]; Qt set [$got]; page: $(echo "$out" | grep '^inuse' | cut -c1-300)"
	unplug 36 cam-h264
}
obs_one() { # obs_one STATE: OBS Studio's PipeWire camera source on cam-modes, nothing chosen but the camera (device_id)
	local st=$1 session got set cfg=$RUN/obs-$1/config
	session_state "$st"
	session=$(modeof cam-modes)
	mkdir -p "$cfg/obs-studio/basic/scenes" "$cfg/obs-studio/basic/profiles/Untitled"
	printf '[General]\nFirstRun=false\nLastVersion=553648131\n[Basic]\nProfile=Untitled\nProfileDir=Untitled\nSceneCollection=Untitled\nSceneCollectionFile=Untitled\n' >"$cfg/obs-studio/global.ini"
	printf '[General]\nName=Untitled\n[Video]\nBaseCX=1280\nBaseCY=720\nOutputCX=1280\nOutputCY=720\n' >"$cfg/obs-studio/basic/profiles/Untitled/basic.ini"
	cat >"$cfg/obs-studio/basic/scenes/Untitled.json" <<'JSON'
{"current_scene": "Scene", "current_program_scene": "Scene", "name": "Untitled", "scene_order": [{"name": "Scene"}],
 "sources": [{"id": "scene", "versioned_id": "scene", "name": "Scene", "settings": {"id_counter": 1, "items": [{"name": "cam", "id": 1, "visible": true}]}},
             {"id": "pipewire-camera-source", "versioned_id": "pipewire-camera-source", "name": "cam", "settings": {"device_id": "cam-modes"OBS_EXTRA}}]}
JSON
	# OBS_FORMAT (WxH): OBS's camera source with an uncompressed format chosen in its properties, YUY2 at that size (row 682 c3)
	sed -i "s|OBS_EXTRA||" "$cfg/obs-studio/basic/scenes/Untitled.json"
	[ -z "${OBS_FORMAT:-}" ] || python3 -I -c '
import json, sys
p, w, h = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
d = json.load(open(p))
for src in d["sources"]:
    if src["id"] == "pipewire-camera-source":
        src["settings"]["format"] = json.dumps({"encoded": False, "video_format": 4, "width": w, "height": h})
json.dump(d, open(p, "w"))' "$cfg/obs-studio/basic/scenes/Untitled.json" "${OBS_FORMAT%x*}" "${OBS_FORMAT#*x}"

	mark "obs-$st" 33
	Xvfb :78 -screen 0 1280x800x24 >"$RUN/xvfb-78.log" 2>&1 &
	local xpid=$!
	sleep 1
	env -u QT_QUICK_BACKEND DISPLAY=:78 QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 XDG_CONFIG_HOME="$cfg" timeout 40 obs --disable-shutdown-check --disable-updater >"$RUN/obs-$st.txt" 2>&1 &
	local pid=$!
	waitfor 35 sh -c "sed -n '/^MARK obs-$st\$/,\$p' '$VCAM_ROOT/video33.log' | grep -q STREAMON" || true
	sleep 3
	# OBS is ended first and on its own (SIGTERM, which it takes as a quit), and its display only after it is gone: killing
	# both at once made OBS 33.0.3's hotkey thread segfault in libobs on the lost display (kernel log, three a run)
	kill -TERM "$pid" 2>/dev/null
	local i=0
	while kill -0 "$pid" 2>/dev/null && [ $i -lt 75 ]; do sleep 0.2; i=$((i + 1)); done
	kill -0 "$pid" 2>/dev/null && echo "OBS did not quit in 15 s after SIGTERM" | tee -a "$RUN/obs-$st.txt"
	kill "$xpid" 2>/dev/null
	wait "$pid" "$xpid" 2>/dev/null
	got=$(modeof cam-modes)
	set=$(after_mark "obs-$st" 33 | grep -E 'S_FMT|STREAMON' | sed 's/^\([^ ]*\) [0-9]* /\1 /' | tr '\n' ';')
	printf 'obs\t%s\t%s\tnone\t%s\t-\t%s\n' "$st" "$session" "$got" "${set:-nothing set}" >>"$RUN/asked.tsv"
	if [ "$got" = "$session" ] && [ -n "$set" ]; then s=PASS; else s=GAP; fi
	echo "$s ask-obs-$st: session [$session] got [$got]; set: ${set:-nothing}; obs: $(grep -i 'camera-portal\|pipewire' "$RUN/obs-$st.txt" | tail -3 | tr '\n' '|' | cut -c1-300)" | tee -a "$ROWS"
}
row_obs_raw() { # continuation 3: OBS with YUY2 at the session's size chosen (a program that takes only uncompressed video)
	start_portal
	[ -f "$RUN/asked.tsv" ] || printf 'kind\tstate\tsession mode\tasked\tgot\texit\tset on the camera, by process\n' >"$RUN/asked.tsv"
	OBS_FORMAT=2592x1944 obs_one never
	OBS_FORMAT=1280x720 obs_one mjpg720
}
row_obs() {
	start_portal
	[ -f "$RUN/asked.tsv" ] || printf 'kind\tstate\tsession mode\tasked\tgot\texit\tset on the camera, by process\n' >"$RUN/asked.tsv"
	for st in never yuyv720 mjpg720; do obs_one "$st"; done
}
row_decodebin() { # Kamoso's camera bin by hand: pipewiresrc by serial into decodebin, against pipewiresrc by serial alone
	session_state never
	local serial
	serial=$(pw-dump 2>/dev/null | python3 -c "
import json,sys
for o in json.load(sys.stdin):
    p=(o.get('info') or {}).get('props') or {}
    if p.get('node.name')=='cam-modes' and o.get('type','').endswith('Node'): print(p.get('object.serial'))")
	for chain in "fakesink" "decodebin ! videoconvert ! fakesink" "video/x-raw ! fakesink"; do
		mark "decodebin-$chain" 33
		timeout 20 gst-launch-1.0 -q pipewiresrc target-object="$serial" stream-properties="$PWPROPS" num-buffers=3 ! $chain >"$RUN/decodebin.txt" 2>&1
		echo "DECODEBIN serial $serial [$chain]: exit $?; $(after_mark "decodebin-$chain" 33 | grep -E 'S_FMT|STREAMON' | cut -d' ' -f3- | tr '\n' ';'); $(tail -1 "$RUN/decodebin.txt" | cut -c1-120)" | tee -a "$ROWS"
	done
}
row_direct_release() { # 0.1.4 (row 682 c2): a program that opened the device itself ends; the unit puts the mode back (VCAM_LINK_TARGET=fifo)
	session_state never
	LD_PRELOAD=$SHIM sparky-stereo-camera watch >"$RUN/direct-watch.log" 2>&1 &
	local wpid=$! m1 m2 m3 m4 hold
	waitfor 20 grep -q "camera cam-modes:.*saved settings applied" "$RUN/direct-watch.log"
	# while another process holds the device, nothing is set
	sleep 30 <>/dev/video33 &
	hold=$!
	QT_PROBE_HOLD_MS=1500 QTPRE "$RUN/probes/qt-probe" /dev/video33 YUYV:640x480 >"$RUN/direct-own.txt" 2>&1
	sleep 3
	m1=$(modeof cam-modes)
	kill "$hold" 2>/dev/null
	wait "$hold" 2>/dev/null
	waitfor 10 grep -q "cam-modes: released" "$RUN/direct-watch.log"
	m2=$(modeof cam-modes)
	[ "$m1" = "YUYV 640 480 30" ] && [ "$m2" = "MJPG 2592 1944 15" ]
	row direct-release-waits-for-every-holder $? "after a Qt program's own YUYV 640x480 with another holder: [$m1]; holder gone: [$m2]"
	# without another holder: the program's close alone, then the next Qt program that asks for none
	QT_PROBE_HOLD_MS=1500 QTPRE "$RUN/probes/qt-probe" /dev/video33 YUYV:640x480 >>"$RUN/direct-own.txt" 2>&1
	waitfor 10 sh -c "[ \$(grep -c 'cam-modes: released' '$RUN/direct-watch.log') -ge 2 ]"
	m3=$(modeof cam-modes)
	mark direct-next 33
	QTPRE "$RUN/probes/qt-probe" /dev/video33 >"$RUN/direct-next.txt" 2>&1
	m4=$(set_by direct-next qt-probe)
	kill "$wpid" 2>/dev/null
	wait "$wpid" 2>/dev/null
	[ "$m3" = "MJPG 2592 1944 15" ] && [ "$m4" = "MJPG 2592x1944" ]
	row direct-release-next-program-gets-the-session-mode $? "after the program's close: [$m3]; the next Qt program set [$m4]; watch: $(grep released "$RUN/direct-watch.log" | tr '\n' '|' | cut -c1-240)"
}
row_inuse_browser() { # the Camera page's line while the Stereo Browser has the camera (row 682 c2)
	unplug 30 cam-imac; unplug 31 cam-a10; unplug 32 cam-flags; unplug 34 cam-vaio; unplug 35 cam-held
	local st out pid prof
	for st in never yuyv720; do
		session_state "$st"
		prof=$RUN/browser-inuse-$st
		mkdir -p "$prof"
		printf 'user_pref("media.navigator.permission.disabled", true);\nuser_pref("media.webrtc.camera.allow-pipewire", true);\nuser_pref("browser.dom.window.dump.enabled", true);\n' >"$prof/user.js"
		printf '<!DOCTYPE html><script>navigator.mediaDevices.getUserMedia({video: true}).then(s => dump("GUM OK " + s.getVideoTracks()[0].label + "\\n"));</script>' >"$RUN/gum-hold.html"
		timeout 40 sparky-stereo-browser --headless --no-remote --profile "$prof" "file://$RUN/gum-hold.html" >"$RUN/browser-inuse-$st.txt" 2>&1 &
		pid=$!
		waitfor 30 grep -q "^GUM OK" "$RUN/browser-inuse-$st.txt" || true
		sleep 2
		out=$(KCM uses inuse 2>/dev/null | grep '^inuse')
		kill "$pid" 2>/dev/null
		pkill -f "browser-inuse-$st" 2>/dev/null
		wait "$pid" 2>/dev/null
		echo "$out" | grep -q "is in use by"
		row "inuse-browser-$st" $? "$out"
	done
	plug 30 cam-imac "FaceTime HD Camera"; plug 31 cam-a10 "EasyCamera"; plug 32 cam-flags "Virtual camera flags"
	plug 34 cam-vaio "Integrated Camera"; plug 35 cam-held "Virtual camera held"
}
pwcpu() { # pwcpu SECONDS: the PipeWire daemon's processor time (user and system, ms) over that many seconds
	local pid t0 t1
	pid=$(sed -n 2p "$RUN/pids")
	t0=$(awk '{print $14 + $15}' "/proc/$pid/stat")
	sleep "$1"
	t1=$(awk '{print $14 + $15}' "/proc/$pid/stat")
	echo $(((t1 - t0) * 1000 / $(getconf CLK_TCK)))
}
conv_client() { # conv_client LABEL CAPS SECONDS: a pipewiresrc client with those caps, streaming for SECONDS; prints its caps
	local label=$1 caps=$2 secs=$3 pid
	gst-launch-1.0 -v pipewiresrc target-object=cam-modes stream-properties="$PWPROPS" ! $caps ! fakesink sync=false >"$RUN/conv-$label.txt" 2>&1 &
	pid=$!
	sleep 2
	pwcpu "$secs" >"$RUN/conv-$label.cpu"
	kill -INT "$pid" 2>/dev/null
	wait "$pid" 2>/dev/null
	grep -o 'GstFakeSink:fakesink0.GstPad:sink: caps = [^;]*' "$RUN/conv-$label.txt" | head -1 | sed 's/.*caps = //' | cut -c1-160
}
row_converter() { # continuation 3 (VCAM_ADAPTER=1): PipeWire's FFmpeg converter on the camera node, three states
	local st session got caps set idle
	for st in never mjpg720 yuyv720; do
		session_state "$st"
		session=$(modeof cam-modes)
		sleep 6
		idle=$(pwcpu 5)
		echo "CPU idle-$st: pipewire $idle ms in 5 s with no client" | tee -a "$ROWS"
		# a program that takes only uncompressed video
		mark "conv-raw-$st" 33
		caps=$(conv_client "raw-$st" video/x-raw 5)
		set=$(after_mark "conv-raw-$st" 33 | grep -E 'S_FMT|STREAMON' | cut -d' ' -f1,3- | tr '\n' ';')
		echo "CPU raw-$st: pipewire $(cat "$RUN/conv-raw-$st.cpu") ms in 5 s" | tee -a "$ROWS"
		got=$(modeof cam-modes)
		echo "$caps" | grep -q 'video/x-raw' && [ "$got" = "$session" ]
		row "converter-raw-$st" $? "session [$session]; camera [$got]; the program got [$caps]; set: $set"
		# a program that takes the held format as it is: untouched, no decode
		mark "conv-held-$st" 33
		if [ "${session%% *}" = MJPG ]; then caps=$(conv_client "held-$st" image/jpeg 5); else caps=$(conv_client "held-$st" "video/x-raw,format=YUY2" 5); fi
		echo "CPU held-$st: pipewire $(cat "$RUN/conv-held-$st.cpu") ms in 5 s" | tee -a "$ROWS"
		got=$(modeof cam-modes)
		[ "$got" = "$session" ] && { echo "$caps" | grep -q 'image/jpeg' || [ "${session%% *}" != MJPG ]; }
		row "converter-held-format-untouched-$st" $? "session [$session]; camera [$got]; the program got [$caps]"
		# a program that names its own mode
		mark "conv-own-$st" 33
		caps=$(conv_client "own-$st" "video/x-raw,format=YUY2,width=640,height=480,framerate=30/1" 3)
		got=$(modeof cam-modes)
		set=$(after_mark "conv-own-$st" 33 | grep -E 'S_FMT|STREAMON' | cut -d' ' -f1,3- | tr '\n' ';')
		[ "$got" = "YUYV 640 480 30" ]
		row "converter-own-mode-$st" $? "camera [$got]; the program got [$caps]; set: $set"
	done
}
row_converter_picture() { # the decoded picture against the camera's own frame (FFmpeg's PSNR), and the frames that arrive
	local psnr n t0 t1
	session_state never
	timeout 30 gst-launch-1.0 -q pipewiresrc target-object=cam-modes stream-properties="$PWPROPS" num-buffers=1 ! video/x-raw ! videoconvert ! pngenc ! filesink location="$RUN/conv-frame.png" >"$RUN/conv-frame.txt" 2>&1
	psnr=$(ffmpeg -hide_banner -i "$VCAM_ROOT/frame-2592x1944.jpg" -i "$RUN/conv-frame.png" -lavfi "[0:v]format=rgb24[a];[1:v]format=rgb24[b];[a][b]psnr" -f null - 2>&1 | grep -o 'average:[0-9.inf]*' | head -1)
	t0=$(date +%s%N)
	timeout 30 gst-launch-1.0 -q pipewiresrc target-object=cam-modes stream-properties="$PWPROPS" num-buffers=45 ! video/x-raw ! fakesink sync=false >"$RUN/conv-count.txt" 2>&1
	t1=$(date +%s%N)
	n=$(((t1 - t0) / 1000000))
	echo "$psnr" | grep -q -E 'average:(inf|[4-9][0-9])'
	row converter-picture-matches-the-camera $? "PSNR against the camera's JPEG: ${psnr:-none} (conv-frame.png); 45 frames at 15 a second took $n ms"
}
row_converter_missing() { # VCAM_ADAPTER=1 VCAM_CONVERTER=video.convert.missing: the converter cannot start; the program gets today's mode and the page says why
	session_state never
	local caps out pid
	gst-launch-1.0 -v pipewiresrc target-object=cam-modes stream-properties="$PWPROPS" ! video/x-raw ! fakesink sync=false >"$RUN/conv-missing.txt" 2>&1 &
	pid=$!
	sleep 3
	out=$(KCM uses inuse 2>/dev/null | grep '^inuse')
	kill -INT "$pid" 2>/dev/null
	wait "$pid" 2>/dev/null
	caps=$(grep -o 'GstFakeSink:fakesink0.GstPad:sink: caps = [^;]*' "$RUN/conv-missing.txt" | head -1 | sed 's/.*caps = //' | cut -c1-100)
	echo "$caps" | grep -q 'video/x-raw' && echo "$out" | grep -q "converter that would decode"
	row converter-missing-said $? "the program got [$caps]; page: $(echo "$out" | cut -c1-330)"
}
row_converter_line() { # the page's line for a program served through the converter
	session_state never
	local out pid
	gst-launch-1.0 pipewiresrc target-object=cam-modes stream-properties="$PWPROPS" ! video/x-raw ! fakesink sync=false >/dev/null 2>&1 &
	pid=$!
	sleep 3
	out=$(KCM uses inuse 2>/dev/null | grep '^inuse')
	kill -INT "$pid" 2>/dev/null
	wait "$pid" 2>/dev/null
	echo "$out" | grep -q "decoded for it into uncompressed video"
	row converter-line-on-the-page $? "$out"
	gst-launch-1.0 pipewiresrc target-object=cam-modes stream-properties="$PWPROPS" ! video/x-raw ! fakesink sync=false >/dev/null 2>&1 &
	pid=$!
	sleep 3
	out=$(LANGUAGE=de LANG=de_DE.UTF-8 LC_ALL=de_DE.UTF-8 KCM inuse 2>/dev/null | grep '^inuse')
	kill -INT "$pid" 2>/dev/null
	wait "$pid" 2>/dev/null
	echo "$out" | grep -q "dekodiert"
	row converter-line-in-german $? "$out"
}
row_wrapper_chain() { # continuation 4: the chain camerabin's wrappercamerabinsrc builds after the source (src-videoconvert, then the filter)
	local st caps1 caps2
	for st in never mjpg720; do
		session_state "$st"
		mark "chain-$st" 33
		timeout 20 gst-launch-1.0 -v pipewiresrc target-object=cam-modes stream-properties="$PWPROPS" num-buffers=3 ! videoconvert name=src-videoconvert ! decodebin ! videoconvert ! fakesink >"$RUN/chain-$st.txt" 2>&1
		caps1=$(grep -o 'pipewiresrc0.GstPad:src: caps = [^,]*, format=(string)[A-Z0-9]*, width=(int)[0-9]*, height=(int)[0-9]*' "$RUN/chain-$st.txt" | head -1 | sed 's/.*caps = //')
		mark "chain2-$st" 33
		timeout 20 gst-launch-1.0 -v pipewiresrc target-object=cam-modes stream-properties="$PWPROPS" num-buffers=3 ! decodebin ! videoconvert ! fakesink >"$RUN/chain2-$st.txt" 2>&1
		caps2=$(grep -o 'pipewiresrc0.GstPad:src: caps = [^,]*, width=(int)[0-9]*, height=(int)[0-9]*' "$RUN/chain2-$st.txt" | head -1 | sed 's/.*caps = //')
		echo "CHAIN $st: session [$(modeof cam-modes)]; videoconvert first, as wrappercamerabinsrc: source gave [$caps1], set $(after_mark "chain-$st" 33 | grep -E 'S_FMT' | cut -d' ' -f3- | head -1); decoder first: source gave [$caps2]" | tee -a "$ROWS"
	done
}
row_wprule() { # a property a WirePlumber rule could put on the camera node at its creation: no V4L2 source property names a mode
	unplug 33 cam-modes
	pw-cli create-node spa-node-factory '{ factory.name=api.v4l2.source node.name=cam-modes node.description="Virtual camera modes" api.v4l2.path="/dev/video33" object.path="v4l2:/dev/video33" media.class="Video/Source" media.role=Camera object.linger=true node.param.Format={ mediaType=video mediaSubtype=mjpg size={ width=2592 height=1944 } framerate={ num=15 denom=1 } } }' >>"$RUN/nodes.log" 2>&1
	waitfor 10 sh -c "[ -n \"\$(pw-cli ls Node | grep 'node.name = \"cam-modes\"')\" ]"
	CLI default cam-modes >/dev/null 2>&1
	mark wprule 33
	gst-launch-1.0 -q $PWSRC stream-properties="$PWPROPS" ! fakesink >"$RUN/wprule.txt" 2>&1
	local p
	p=$(set_by wprule pipewire)
	echo "WPRULE node created with node.param.Format (MJPG 2592x1944 at 15): PipeWire set [$p]; daemon: $(grep -i "node param" "$RUN/pipewire.log" | tail -1)" | tee -a "$ROWS"
	unplug 33 cam-modes
	plug 33 cam-modes "Virtual camera modes"
}

case $PHASE in
stop)
	. "$ENVFILE" 2>/dev/null
	for p in $(cat "$RUN/pids" 2>/dev/null); do kill "$p" 2>/dev/null; done
	exit 0
	;;
before-upgrade)
	start_session
	PLUGIN=$(dpkg -L sparky-stereo-camera | grep 'kcm_sparkystereo_camera.so$')
	echo "== $(date -u +%FT%TZ) phase before-upgrade, sparky-stereo-camera $(dpkg-query -W -f='${Version}' sparky-stereo-camera)" | tee -a "$ROWS"
	row_before_upgrade
	exit 0
	;;
after-upgrade)
	. "$ENVFILE"
	PLUGIN=$(dpkg -L sparky-stereo-camera | grep 'kcm_sparkystereo_camera.so$')
	echo "== $(date -u +%FT%TZ) phase after-upgrade, sparky-stereo-camera $(dpkg-query -W -f='${Version}' sparky-stereo-camera)" | tee -a "$ROWS"
	row_after_upgrade
	exit 0
	;;
esac
start_session
PLUGIN=$(dpkg -L sparky-stereo-camera | grep 'kcm_sparkystereo_camera.so$')
echo "== $(date -u +%FT%TZ) phase $PHASE, sparky-stereo-camera $(dpkg-query -W -f='${Version}' sparky-stereo-camera), plugin $PLUGIN" | tee -a "$ROWS"
[ $# = 0 ] && set -- imac refusal flags cluster a10 a10manual modes page sentence vaio watch notfound restart gone retry who
for r in "$@"; do "row_$r"; done
echo "== $(date -u +%FT%TZ) done: $(grep -c '^PASS' "$ROWS") PASS, $(grep -c '^FAIL' "$ROWS") FAIL, $(grep -c '^GAP' "$ROWS") GAP" | tee -a "$ROWS"
