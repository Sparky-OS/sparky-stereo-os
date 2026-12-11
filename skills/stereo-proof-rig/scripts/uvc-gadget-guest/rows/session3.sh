#!/bin/bash
sed -n 100,160p /usr/share/wireplumber/wireplumber.conf
sed -n 425,452p /usr/share/wireplumber/wireplumber.conf
sed -n 538,552p /usr/share/wireplumber/wireplumber.conf
ls /usr/share/wireplumber/scripts/monitors/ /usr/share/wireplumber/scripts/ 2>&1 | head -40
grep -rn 'seat' /usr/share/wireplumber/scripts/monitors/v4l2/enumerate-device.lua /usr/share/wireplumber/scripts/monitors/*.lua 2>/dev/null | head -20
loginctl list-sessions; loginctl list-seats
