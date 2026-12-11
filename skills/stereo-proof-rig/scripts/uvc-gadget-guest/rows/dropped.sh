#!/bin/bash
# Row 682, continuation 9: a frame PipeWire's converter left out (sparky.video.frame-dropped on the camera's node, PipeWire
# +stereo3d10) is said on the Camera page and kept by the problems engine, in the person's language; the camera applied
# again (plugged in again, its node new) clears it. A WirePlumber rule puts the property on the node here: the rig's camera
# never sends a frame larger than the converter's buffer (that buffer holds the camera's own largest frame since
# +stereo3d8), so the converter's side is proved by tests/converter-frame-size.c of PipeWire's recipe. Needs rows/probes.sh.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
KP=/var/lib/rig/probes/kcm-probe
PLUGIN=$(dpkg -L sparky-stereo-camera | grep 'kcm_sparkystereo_camera.so$')
[ -x "$KP" ] || { gap dropped "kcm-probe not built"; exit 0; }
KCM() { P env QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$@" "$KP" "$PLUGIN" wait=3000 inuse 2>>/tmp/kcm-probe.err; }
C=/home/person/.config/wireplumber/wireplumber.conf.d
F=$C/91-rig-frame-dropped.conf
replug() {
	P systemctl --user restart wireplumber
	sleep 3
	bash "$K/guest/gadget.sh" unplug >/dev/null; bash "$K/guest/gadget.sh" plug >/dev/null
	H=$(hostnode)
	waitfor 20 sh -c "[ -n \"\$(P pw-dump 2>/dev/null | grep -F '\"api.v4l2.path\": \"$H\"')\" ]"
	CAM=$(cam_field node.name)
}
P mkdir -p $C
P tee $F >/dev/null <<'CONF'
monitor.v4l2.rules = [
  {
    matches = [ { node.name = "~v4l2_input.*" } ]
    actions = { update-props = { sparky.video.frame-dropped = "2000000 bytes, the buffer holds 1000000" } }
  }
]
CONF
replug
echo "the camera's node: sparky.video.frame-dropped = [$(cam_field sparky.video.frame-dropped)]"
# the unit keeps it at its second pass after the camera appeared (its first apply clears a frame of an earlier node)
# the key of the kept problem, from the engine's JSON list (any string that starts with frame-dropped:)
keyof() { P sparky-stereo-problems list --json sparky-stereo-camera 2>/dev/null | python3 -c '
import json, sys
def walk(o):
    if isinstance(o, dict):
        for v in o.values(): yield from walk(v)
    elif isinstance(o, list):
        for v in o: yield from walk(v)
    elif isinstance(o, str) and o.startswith("frame-dropped:"):
        yield o
try:
    print(next(walk(json.load(sys.stdin)), ""))
except Exception:
    print("")'; }
key=""
for _ in $(seq 1 24); do key=$(keyof); [ -n "$key" ] && break; sleep 0.5; done
list=$(P sparky-stereo-problems list sparky-stereo-camera 2>&1)
[ -n "$key" ]
row dropped-kept $? "the problems engine keeps [$key]: $(echo "$list" | grep -m1 -i 'larger\|frame' | cut -c1-200)"
de=$(P sparky-stereo-problems text --lang de sparky-stereo-camera "$key" 2>&1)
echo "$de" | grep -q 'größer war als erwartet'
row dropped-kept-de $? "in German: $(echo "$de" | head -c 200)"
en=$(KCM)
echo "$en" | grep -q 'the camera sent a picture larger than expected, and it was left out.'
row dropped-page $? "the page: $(echo "$en" | grep '^inuse' | cut -c1-300)"
pt=$(KCM LANGUAGE=pt_BR LANG=pt_BR.UTF-8)
echo "$pt" | grep -q 'enviou uma imagem maior que o esperado'
row dropped-page-pt_BR $? "the page in Brazilian Portuguese: $(echo "$pt" | grep '^inuse' | cut -c1-300)"
P rm -f $F
replug
sleep 5
echo "the camera's node now: sparky.video.frame-dropped = [$(cam_field sparky.video.frame-dropped)]"
left=$(keyof)
[ -z "$left" ]
row dropped-cleared $? "the camera plugged in again without it: kept frame-dropped problem [${left}]"
en=$(KCM)
echo "$en" | grep -q 'larger than expected' && rc=1 || rc=0
row dropped-page-cleared $rc "the page: $(echo "$en" | grep '^inuse' | cut -c1-200)"
