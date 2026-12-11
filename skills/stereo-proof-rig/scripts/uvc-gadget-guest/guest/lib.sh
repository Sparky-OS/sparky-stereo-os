# The real-driver camera rig (row 682): sourced by the rows in the guest (as root).
# P runs a command as the person in their session (their user manager's bus and runtime folder).
P() { runuser -u person -- env XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
	HOME=/home/person LANG=C.UTF-8 "$@"; }
now() { date -u +%FT%T.%3NZ; }
K=/kit/uvc-gadget-guest
FEEDLOG=/var/log/rig/feeder.log
# the feeder's lines since a mark: mark NAME, then since NAME
mark() { echo "FEEDER MARK $1" >>"$FEEDLOG"; }
since() { sed -n "/^FEEDER MARK $1\$/,\$p" "$FEEDLOG"; }
hostnode() { bash "$K/guest/gadget.sh" nodes "${1:-0}" | sed -n 's/^HOST //p'; } # hostnode [CAMERA]
