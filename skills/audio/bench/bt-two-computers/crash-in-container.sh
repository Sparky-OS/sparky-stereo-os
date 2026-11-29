#!/bin/bash
# crash-in-container.sh: runs inside the crash rig container as uid 1000 (crash.sh starts it). kdeconnectd on a private
# session bus, under gdb: gdb stops it at a signal, prints the backtrace of every thread and writes the core to /work,
# then ends it, so the kernel never dumps a core (nothing reaches the host's crash handler). The calls are the ones the
# main session made on the real machine: linkProviders, then setLinkProviderState NAME false, then linkProviders again.
# NAME comes from CALL_NAME (default Bluetooth, the display name); /work receives gdb.txt, calls.txt and the core.
set -uo pipefail
export HOME=/work/home QT_QPA_PLATFORM=offscreen XDG_RUNTIME_DIR=/work/run LANG=C.UTF-8
mkdir -p "$HOME" "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
D=$(dpkg -L kdeconnect | awk '/\/kdeconnectd$/ && !seen { print; seen = 1 }')
NAME=${CALL_NAME:-Bluetooth}
dbus-run-session -- bash -c '
gdb -batch -ex "set pagination off" -ex "handle SIGPIPE nostop noprint" -ex run -ex "info signals SIGSEGV" \
	-ex "bt full 12" -ex "thread apply all bt 10" -ex "generate-core-file /work/kdeconnectd.core" -ex kill \
	--args "$0" >/work/gdb.txt 2>&1 &
G=$!
# wait until the daemon under gdb owns its name; asking the bus whether it has an owner activates nothing, while a call
# to org.kde.kdeconnect would start a second daemon from its D-Bus service file
for _ in $(seq 1 60); do
	dbus-send --session --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.NameHasOwner string:org.kde.kdeconnect 2>/dev/null | grep -q "boolean true" && break
	sleep 1
done
{
echo "== linkProviders before"; qdbus6 org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.linkProviders 2>&1
echo "== setLinkProviderState $1 false"; qdbus6 org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.setLinkProviderState "$1" false 2>&1; echo "exit $?"
sleep 3
echo "== linkProviders after"; qdbus6 org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon.linkProviders 2>&1; echo "exit $?"
echo "== disabled_link_providers in the configuration"; grep -i -A1 "disabled" "$HOME"/.config/kdeconnect/config 2>&1
} >/work/calls.txt
qdbus6 org.kde.kdeconnect /MainApplication quit >/dev/null 2>&1
for _ in $(seq 1 20); do kill -0 $G 2>/dev/null || break; sleep 1; done
kill $G 2>/dev/null
wait $G 2>/dev/null
' "$D" "$NAME"
ls -l /work
