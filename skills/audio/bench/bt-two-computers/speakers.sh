#!/bin/bash
# speakers.sh PORT [chosen|own]: give the guest on PORT an output of its own. The rig's guests have no sound card, so without
# this the only output is PipeWire's dummy and any Bluetooth sink becomes the default by WirePlumber's ordinary choice: a row
# about who takes the default then shows nothing.
#   chosen (default): a null sink "Speakers" chosen as the person's default output (pactl set-default-sink, which WirePlumber
#     keeps as default.configured.audio.sink).
#   own: a null sink "Speakers" and a null source "Microphone" that nobody chose, ranked as WirePlumber ranks a machine's
#     first analog card (priority.session 1009 and 2009, WirePlumber's monitors/alsa.lua), the usual state of a fresh install.
#     WirePlumber ranks Bluetooth nodes 1010 and 2010 (monitors/bluez/name-node.lua), one above.
set -euo pipefail
PORT=${1:?guest port}; MODE=${2:-chosen}; HERE=$(cd "$(dirname "$0")" && pwd)
case $MODE in
chosen)
	"$HERE/vm.sh" "$PORT" rig 'pactl load-module module-null-sink sink_name=speakers sink_properties=device.description=Speakers >/dev/null
for _ in $(seq 1 20); do pactl list short sinks | grep -q "	speakers	" && break; sleep 0.5; done
pactl set-default-sink speakers
# WirePlumber applies the choice a moment later; until then get-default-sink can print @DEFAULT_SINK@
for _ in $(seq 1 20); do [ "$(pactl get-default-sink)" = speakers ] && break; sleep 0.5; done
echo "default: $(pactl get-default-sink)"' ;;
own)
	"$HERE/vm.sh" "$PORT" rig 'pw-cli create-node adapter "{ factory.name=support.null-audio-sink node.name=speakers node.description=Speakers media.class=Audio/Sink audio.position=[ FL FR ] object.linger=true priority.session=1009 priority.driver=1009 }" >/dev/null
pw-cli create-node adapter "{ factory.name=support.null-audio-sink node.name=microphone node.description=Microphone media.class=Audio/Source audio.position=[ FL FR ] object.linger=true priority.session=2009 priority.driver=2009 }" >/dev/null
for _ in $(seq 1 20); do [ "$(pactl get-default-sink)" = speakers ] && [ "$(pactl get-default-source)" = microphone ] && break; sleep 0.5; done
echo "default output: $(pactl get-default-sink)"
echo "default input: $(pactl get-default-source)"
echo "chosen by the person: output $(pw-metadata 0 default.configured.audio.sink 2>/dev/null | grep -c value), input $(pw-metadata 0 default.configured.audio.source 2>/dev/null | grep -c value)"' ;;
*) echo "speakers.sh: mode $MODE is neither chosen nor own" >&2; exit 2 ;;
esac
