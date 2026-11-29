#!/bin/bash
# vm.sh PORT root|rig 'commands': run them in one rig computer, as root or as the session user `rig` with its session bus
# (the script goes in on standard input, so no quoting layer of ssh reaches it). Needs RIG_KEY.
set -euo pipefail
P=${1:?port}; WHO=${2:?root or rig}; CMD=${3:?commands}
O=(-i "${RIG_KEY:?}" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=20 -o LogLevel=ERROR -o BatchMode=yes)
if [ "$WHO" = root ]; then
	printf '%s\n' "$CMD" | ssh "${O[@]}" -p "$P" root@127.0.0.1 'cat >/tmp/rootcmd.sh; bash /tmp/rootcmd.sh'
else
	printf 'export XDG_RUNTIME_DIR=/run/user/1001 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus\n%s\n' "$CMD" |
		ssh "${O[@]}" -p "$P" root@127.0.0.1 'cat >/tmp/rigcmd.sh; chmod 644 /tmp/rigcmd.sh; runuser -u rig -- bash /tmp/rigcmd.sh'
fi
