#!/bin/bash
# speakers.sh PORT: give the guest on PORT an output of its own, a PipeWire null sink "Speakers", and choose it as the
# person's default output (pactl set-default-sink, which WirePlumber keeps as default.configured.audio.sink). The rig's
# guests have no sound card, so without this the only output is PipeWire's dummy and any Bluetooth sink becomes the
# default by WirePlumber's ordinary choice: a row about who takes the default then shows nothing.
set -euo pipefail
PORT=${1:?guest port}; HERE=$(cd "$(dirname "$0")" && pwd)
"$HERE/vm.sh" "$PORT" rig 'pactl load-module module-null-sink sink_name=speakers sink_properties=device.description=Speakers >/dev/null
for _ in $(seq 1 20); do pactl list short sinks | grep -q "	speakers	" && break; sleep 0.5; done
pactl set-default-sink speakers
# WirePlumber applies the choice a moment later; until then get-default-sink can print @DEFAULT_SINK@
for _ in $(seq 1 20); do [ "$(pactl get-default-sink)" = speakers ] && break; sleep 0.5; done
echo "default: $(pactl get-default-sink)"'
