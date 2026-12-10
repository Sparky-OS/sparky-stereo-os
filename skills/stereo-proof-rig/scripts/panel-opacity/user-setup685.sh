#!/bin/bash
# SPDX-License-Identifier: MIT
# USER_SETUP of queue row 685 for login-splash/login.sh, after HOME is made (and a CONFIG_SEED copied into it):
#   LOOK=ID          the account's look, applied as the ISO applies it (the skill's translucency-probe/user-setup.sh:
#                    plasma-apply-lookandfeel -a, which writes kdeglobals and the look's defaults; Plasma lays the
#                    desktop out from that look at the first start of plasmashell)
#   CHOSEN=0|1|2     the person's own opacity choice for every panel of a seeded account (Adaptive, Opaque,
#                    Translucent), written where Plasma's panel settings write it: plasmashellrc
#                    [PlasmaViews][Panel ID] panelOpacity (plasma-workspace 6.7.4 shell/panelview.cpp setOpacityMode)
#   UNSET=1          remove panelOpacity from every panel of a seeded account (an account whose opacity was never set)
# The account's plasmashellrc before the login is kept as CASE/plasmashellrc-before.
set -u
LOOK=${LOOK:-} bash /rig-scripts/translucency-probe/user-setup.sh
rc=$HOME/.config/plasmashellrc
if [ -n "${CHOSEN:-}${UNSET:-}" ]; then
	[ -f "$rc" ] || { echo "no plasmashellrc in the seed" >> "$CASE/setup-fail.txt"; exit 1; }
	for g in $(sed -n 's/^\[PlasmaViews\]\[Panel \([0-9]*\)\]$/\1/p' "$rc" | sort -u); do
		if [ -n "${UNSET:-}" ]; then
			kwriteconfig6 --file plasmashellrc --group PlasmaViews --group "Panel $g" --key panelOpacity --delete
		else
			kwriteconfig6 --file plasmashellrc --group PlasmaViews --group "Panel $g" --key panelOpacity "$CHOSEN"
		fi
	done
fi
cp "$rc" "$CASE/plasmashellrc-before" 2>/dev/null || true
