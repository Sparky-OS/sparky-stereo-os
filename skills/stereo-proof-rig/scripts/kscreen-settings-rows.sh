#!/bin/bash
# SPDX-FileCopyrightText: 2027 Daniel Campos Ramos
# SPDX-License-Identifier: GPL-3.0-or-later
# usage: OUTPUT_SETTINGS=/path/output-settings.so dbus-run-session -- kscreen-settings-rows.sh OUT BINDIR|installed kept|lost KEPT
# KEPT: how many rows must be kept, so that a run whose rows could not be made does not pass. "lost": a build known to lose settings.
# Needs gcc, liblcms2-2, python3, KWin and a libkscreen; OUTPUT_SETTINGS is kwin-output-settings.cpp built for that KWin.
# CAPS: the capabilities the virtual outputs report (all by default). STEREO_PAIR: kscreen-stereo-pair.cpp built, or the pair's row
# is skipped. DOCTOR, LAUNCHER: other programs in place of the build's, to plant a fault. About three minutes.
# each setting the backend applies: set on the direct road, the scale changed through the screen service, everything read back on the direct road.
# A row is judged on four things: the value asked for stands in the tool's listing after the setting call and not before it, that call's
# exit, the whole listing before and after the change through the service, and the requests the service sent to the compositor.
out=$1 B=$2 want=$3 min=${4:?how many rows must be kept}; here=$(cd "$(dirname "$0")" && pwd); : "${OUTPUT_SETTINGS:?kwin-output-settings.cpp, built}"; mkdir -p $out; export HOME=$out/home XDG_RUNTIME_DIR=/tmp/r LIBGL_ALWAYS_SOFTWARE=1 LANG=C.UTF-8 NO_AT_BRIDGE=1; rm -rf $HOME; mkdir -p -m700 $HOME $XDG_RUNTIME_DIR /tmp/.X11-unix; date -u
if [ $B = installed ]; then doctor=/usr/bin/kscreen-doctor launcher=/usr/lib/x86_64-linux-gnu/libexec/kf6/kscreen_backend_launcher; dpkg-query -W libkscreen-bin libkf6screen8
else export QT_PLUGIN_PATH=$B:/usr/lib/x86_64-linux-gnu/qt6/plugins; doctor=$B/kscreen-doctor; launcher=$(ls $B/kscreen_backend_launcher $B/../bin/kf6/kscreen_backend_launcher 2>/dev/null | head -1); echo "$doctor $launcher"; fi
doctor=${DOCTOR:-$doctor} launcher=${LAUNCHER:-$launcher}
gcc -shared -fPIC -o /tmp/caps.so $here/kwin-output-capabilities.c || exit 1; cp /usr/bin/kwin_wayland /tmp/kwin_wayland
python3 -c 'import ctypes as c; l=c.CDLL("liblcms2.so.2"); f=l.cmsCreate_sRGBProfile; f.restype=c.c_void_p; l.cmsSaveProfileToFile.argtypes=[c.c_void_p,c.c_char_p]; p=f(); [l.cmsSaveProfileToFile(p,n) for n in (b"/tmp/a.icc",b"/tmp/b.icc")]'
env KWIN_OUTPUT_CAPABILITIES=${CAPS:-0xfffffff} LD_PRELOAD="/tmp/caps.so $OUTPUT_SETTINGS" KWIN_VIRTUAL_STEREO_MODES=1 /tmp/kwin_wayland --virtual --output-count 2 --xwayland --socket=sub --width 1280 --height 800 > $out/kwin.log 2>&1 & k=$!
for i in $(seq 60); do [ -S $XDG_RUNTIME_DIR/sub ] && break; sleep .5; done; sleep 3
export WAYLAND_DISPLAY=sub DISPLAY=$(ls /tmp/.X11-unix | sed 's/X/:/' | head -1)
QT_QPA_PLATFORM=wayland WAYLAND_DEBUG=client $launcher > $out/launcher.log 2>&1 & l=$!; sleep 2
direct(){ QT_QPA_PLATFORM=wayland timeout -k 2 12 $doctor "$@"; }
show(){ direct -o | sed 's/\x1b\[[0-9;]*m//g' | grep -vE '^[[:space:]]*(Scale|Geometry):'; direct -j | python3 -c 'import json,sys
for o in json.load(sys.stdin)["outputs"]:
  for k,v in sorted(o.items()):
    if k not in("scale","size","modes","preferredModes","currentModeId"): print("json",o["id"],k,json.dumps(v))'; }
reqs(){ tail -c +$1 $out/$2 | grep -oE 'kde_output_configuration_v2#[0-9]*\.set_[a-z_]*\([^)]*\)|kde_output_configuration_v2#[0-9]*\.(mode|enable|position|transform|overscan|scale)\([^)]*\)|\.applied\(\)|\.failed\(\)' | sed 's/kde_output_configuration_v2#[0-9]*\.//; s/kde_output_device_v2#\([0-9]*\)/out\1/'; }
direct -o > $out/start.txt; kept=0 lost=0 notset=0 skipped=0 failed=0 n=0; s=1.5
row(){ # NAME ASKED VERBS...: ASKED is a pattern of the listing's line, the verbs go in one call; SET=program sets it instead of the tool
  local name=$1 asked=$2; shift 2; set_it "$@"
  if [ $rs != 0 ] || [ $had != 0 ] || [ $has = 0 ]; then v=FAIL; failed=$((failed+1)); why=" | NOT SET: asked for [$asked], which the listing had $had times before and $has after; $(said)"
  else change; why=" | $through"; fi
  echo "$v $name: set exit $rs [$sent] shows [$shows]$why"; }
refused(){ # NAME EXIT REASON VERBS...: this rig's screens cannot take it, and the tool must say so
  local name=$1 want=$2 reason=$3; shift 3; had=0 asked=; set_it "$@"
  if [ $rs = $want ] && grep -qE "$reason" $out/set-$n.log && [ -z "$shows" ]; then v=NOT-SETTABLE; notset=$((notset+1)); else v=FAIL; failed=$((failed+1)); fi
  echo "$v $name: exit $rs (want $want), shows [$shows], $(said)"; }
said(){ echo "the tool said [$(grep -vE '^\[|^$' $out/set-$n.log | tail -1 | cut -c1-200)]"; }
set_it(){ n=$((n+1)); show > /tmp/0; QT_QPA_PLATFORM=wayland WAYLAND_DEBUG=client timeout -k 2 12 ${SET:-$doctor} "$@" > $out/set-$n.log 2>&1; rs=$?; sleep .5; show > /tmp/1
  had=$(grep -cE -- "$asked" /tmp/0); has=$(grep -cE -- "$asked" /tmp/1)
  shows=$(diff /tmp/0 /tmp/1 | grep '^>' | sed 's/^> *//' | tr -s '\t ' ' ' | tr '\n' ';'); sent=$(reqs 1 set-$n.log | grep -vE '^set_(priority|replication_source)' | tr '\n' ' '); }
change(){ # the scale through the service
  [ $s = 1.5 ] && s=1.25 || s=1.5
  at=$(($(stat -c %s $out/launcher.log)+1)); KSCREEN_BACKEND_INPROCESS=0 QT_QPA_PLATFORM=offscreen timeout -k 2 12 $doctor output.1.scale.$s ${PAIR:+$PAIR.$s} > /tmp/svc 2>&1; r=$?; sleep .6; show > /tmp/2
  q=$(reqs $at launcher.log | grep -vE '^set_(priority|replication_source)|^scale|applied' | tr '\n' ' '); scaled=$(reqs $at launcher.log | grep -c '^scale'); d=$(diff /tmp/1 /tmp/2 | grep '^[<>]' | tr -s '\t ' ' ' | tr '\n' ';')
  if [ $r = 0 ] && [ -z "$q" ] && [ -z "$d" ] && [ $scaled = $([ -n "$PAIR" ] && echo 2 || echo 1) ] && grep -q "\"scale\": *$s" <(direct -j); then v=KEPT; kept=$((kept+1)); else v=LOST; lost=$((lost+1)); fi
  through="scale $s through the service exit $r, scale requests $scaled, other requests [$q], listing changed [$d]$(head -c 200 /tmp/svc)"; }
row customMode '1000x700@59\.' output.1.addCustomMode.1000.700.60000.full
row customModeReduced '1280x720@74\.' output.1.addCustomMode.1280.720.75000.reduced
row hdr '^json 1 hdr true' output.1.hdr.enable
row iccProfile '^[[:space:]]*Color profile source: ICC' output.1.iccprofile./tmp/a.icc output.1.colorProfileSource.ICC
row colorProfileSource '^[[:space:]]*Color profile source: EDID' output.1.colorProfileSource.EDID
row hdrIccProfile 'HDR ICC profile: /tmp/b.icc' output.1.hdrIccProfile./tmp/b.icc
row hdrColorProfileSource 'HDR color profile source: ICC' output.1.hdrColorProfileSource.ICC
row wcg '^json 1 wcg true' output.1.wcg.enable
row sdrBrightness '^json 1 sdr-brightness 310' output.1.sdr-brightness.310
row sdrGamut 'SDR gamut wideness: 35%' output.1.sdrGamut.35
row maxBrightnessOverride 'Peak brightness: .*overridden with: 900 nits' output.1.maxBrightnessOverride.900
row maxAverageBrightnessOverride 'Max average brightness: .*overridden with: 300 nits' output.1.maxAverageBrightnessOverride.300
row minBrightnessOverride 'Min brightness: .*overridden with: 5e-07 nits' output.1.minBrightnessOverride.50
row brightness '^json 1 brightness 0\.4$' output.1.brightness.40
row dimming 'dimming to 61%' output.1.dimming.61
row colorPowerTradeoff 'prefer efficiency' output.1.colorPowerTradeoff.preferEfficiency
row ddcCi '^json 1 ddcCiAllowed false' output.1.ddcCi.disallow
row maxbpc '^json 1 maxBpc 10' output.1.maxbpc.10
row edrPolicy '^json 1 edrPolicy 0' output.1.edrPolicy.never
row sharpness 'Sharpness control: supported, set to 44%' output.1.sharpness.44
row autoBrightness 'Automatic brightness: supported, enabled' output.1.autoBrightness.enable
row abmLevel 'Adaptive backlight modulation: supported, set to 3' output.1.abm.3
row autoRotatePolicy '^json 1 autoRotatePolicy 2' output.1.autoRotatePolicy.always
row overscan '^json 1 overscan 5' output.1.overscan.5
row vrrPolicy '^json 1 vrrPolicy 1' output.1.vrrpolicy.always
row rgbRange '^json 1 rgbRange 2' output.1.rgbrange.limited
row mirror '^json 2 replicationSource 1' output.2.mirror.1
row mirrorNone '^json 2 replicationSource 0' output.2.mirror.none
row swapEyes '^json 1 stereoSwapEyes true' output.1.swapEyes.enable
row anaglyph '^json 1 anaglyph true' output.1.anaglyph.enable
row otherStereoFormats '^json 1 otherStereoFormats true' output.1.otherStereoFormats.enable
row sideBySideFullTiming '^json 1 sideBySideFullTiming 1' output.1.sideBySideFullTiming.blankingKept
row stereoDepth '^json 1 stereoDepthSource 0' output.1.stereoDepth.flat
row viewingDistance 'viewing distance 180' output.1.viewingDistance.180
row colorIntensity '^json 1 colorIntensity 1\.35' output.1.colorIntensity.135
refused transmissionSize 0 'at most QSize\(-1, -1\)' output.1.transmissionSize.640x480 # no link behind a virtual output; the tool ends 0 when it refuses a value
row automaticMode '^json 1 automaticMode false' output.1.automaticMode.disable
row stereoGlasses '^json 1 stereoGlasses true' output.1.stereoGlasses.enable
row rotation '^json 1 rotation 2' output.1.rotation.left
row position '^json 2 pos .*2000, "y": 100' output.2.position.2000,100
row mode '[0-9]+:1000x700@59\.[0-9]*\*' output.1.mode.1000x700@60
row priority '^json 1 priority 1$' output.1.priority.1
row disable '^json 2 enabled false' output.2.disable
row enable '^json 2 enabled true' output.2.enable
if [ -n "$STEREO_PAIR" ]; then SET=$STEREO_PAIR; PAIR=output.2.scale; row stereoPair '^json 1 stereoPairMode 1'; unset SET PAIR # one scale for both
else skipped=$((skipped+1)); echo "SKIPPED stereoPair: kscreen-doctor has no verb for it; give STEREO_PAIR, kscreen-stereo-pair.cpp built"; fi
kill -0 $k 2>/dev/null && kill -0 $l 2>/dev/null || { failed=$((failed+1)); echo "FAIL the compositor or the screen service ended before the rows did"; }
kill $l $k; wait $l $k 2>/dev/null; date -u; all=$(($(grep -cE '^(row|refused) ' "$0")+1)); [ $((n+skipped)) = $all ] || { failed=$((failed+1)); echo "FAIL $((n+skipped)) rows ran, this script has $all"; }
if [ $want = lost ]; then [ $lost -gt 0 ] && [ $failed = 0 ] && e=0 v="KNOWN-FAIL, this build loses settings" || e=1 v="NOT THE KNOWN FAULT"
else [ $lost = 0 ] && [ $failed = 0 ] && [ $kept -ge $min ] && e=0 v=PASSED || e=1 v=FAILED; [ $skipped = 0 ] || v="$v, WITH $skipped SKIPPED"; fi
echo "RESULT: $v: $n settings of $all, $kept kept (at least $min wanted), $lost lost, $failed not set as asked, $notset refused by the tool for a stated reason, $skipped skipped, exit $e"; exit $e
