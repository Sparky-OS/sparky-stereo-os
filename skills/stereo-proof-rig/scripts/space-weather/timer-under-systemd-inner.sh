#!/bin/bash
# SPDX-License-Identifier: MIT
# timer-under-systemd-inner.sh (root, in a throwaway container with systemd as PID 1 and dbus-user-session installed): the
# service and its timer under a real user manager, with the timer shortened by a drop-in (first run 10 s after the
# manager starts, then 30 s after each start; one empty assignment first, since an empty OnUnitActiveSec= would also reset
# the OnStartupSec= before it): (1) space weather off: one run, the timer stopped by the program, no run
# after; (2) switched on and StartUnit on the timer more than 30 s after the last run: a run at once; (3) StopUnit and
# StartUnit a few seconds after a run: the next run 30 s after that run, not at once. Prints PASS or FAIL per check.
set -u
U=sparky-stereo-spaceweather; fails=0
say() { printf '%s %s\n' "$(date -u +%T.%3N)" "$*"; }
check() { if [ "$2" = "$3" ]; then echo "PASS $1: $3"; else echo "FAIL $1: wanted '$2' got '$3'"; fails=$((fails + 1)); fi; }
id person > /dev/null 2>&1 || useradd -m -u 1000 person
mkdir -p /etc/systemd/user/$U.timer.d
printf '[Timer]\nOnStartupSec=\nOnStartupSec=10s\nOnUnitActiveSec=30s\nAccuracySec=1s\n' > /etc/systemd/user/$U.timer.d/short.conf
mkdir -p /home/person/.config; printf '[Weather]\nLook=Photoreal\n' > /home/person/.config/sparky-stereo-weatherrc; chown -R person: /home/person
as() { runuser -u person -- env XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus "$@"; }
laststart() { as systemctl --user show $U.service -p ExecMainStartTimestampMonotonic --value; }
now_us() { awk '{printf "%d\n", $1 * 1000000}' /proc/uptime; }
systemctl start user@1000.service || { echo "FAIL the user manager did not start"; exit 1; }
for i in $(seq 30); do as systemctl --user is-system-running 2>/dev/null | grep -q -E 'running|degraded' && break; sleep 1; done
say "manager: $(as systemctl --user is-system-running) timer: $(as systemctl --user is-active $U.timer) enabled: $(as systemctl --user is-enabled $U.timer)"
say "timer's drop-ins: $(as systemctl --user show $U.timer -p DropInPaths --value)"
# (1) off
sleep 14
say "after the first elapse: timer $(as systemctl --user is-active $U.timer), service last start $(laststart)"
first=$(laststart)
sleep 45
check "off: the timer stopped by the program" inactive "$(as systemctl --user is-active $U.timer)"
check "off: no start after the first (last start unchanged 45 s later)" "$first" "$(laststart)"
check "off: one line said" 1 "$(journalctl _SYSTEMD_USER_UNIT=$U.service --no-pager -o cat | grep -c 'its timer is stopped for this session')"
journalctl _SYSTEMD_USER_UNIT=$U.service --no-pager -o short-iso-precise | tail -3
# (2) switched on, the last run more than 30 s ago
printf '[Weather]\nLook=RealWeather\n' > /home/person/.config/sparky-stereo-weatherrc
t=$(now_us)
as busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager StartUnit ss $U.timer replace
for i in $(seq 100); do [ "$(laststart)" != "$first" ] && break; sleep 0.1; done
second=$(laststart)
say "StartUnit on the timer at $t us; the service started at $second us"
d=$(( (second - t) / 1000 ))
check "on: a run at once after StartUnit (within 2 s)" yes "$([ "$second" != "$first" ] && [ $d -lt 2000 ] && echo yes || echo "no ($d ms)")"
check "on: the timer active" active "$(as systemctl --user is-active $U.timer)"
# (3) StopUnit and StartUnit 5 s after a run: the next at that run + 30 s
sleep 5
as busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager StopUnit ss $U.timer replace
as busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager StartUnit ss $U.timer replace
t3=$(now_us)
for i in $(seq 400); do [ "$(laststart)" != "$second" ] && break; sleep 0.1; done
third=$(laststart)
gap=$(( (third - second) / 1000 )); wait3=$(( (third - t3) / 1000 ))
say "restarted at $t3 us; next start $third us: $gap ms after the run before, $wait3 ms after StartUnit"
check "restart within the interval: the next run 30 s after the last (29 to 32 s)" yes "$([ $gap -ge 29000 ] && [ $gap -le 32000 ] && echo yes || echo "no ($gap ms)")"
journalctl _SYSTEMD_USER_UNIT=$U.service --no-pager -o short-iso-precise | tail -6
echo "$(( 6 - fails )) passed, $fails failed"
exit $fails
