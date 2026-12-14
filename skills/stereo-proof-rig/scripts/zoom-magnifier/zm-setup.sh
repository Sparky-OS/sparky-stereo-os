#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# USER_SETUP for login.sh (row 824): the person's own settings for one effect, written before the first login, as the
# Accessibility page writes them. EFFECT zoom or magnifier is enabled; each zoom step doubles; MAG_DEPTH, when set, is the
# Magnifier's [Effect-magnifier] Depth (percent of the popped limit).
set -eu
case ${EFFECT:?zoom or magnifier} in
zoom) kwriteconfig6 --file kwinrc --group Plugins --key zoomEnabled true ;;
magnifier) kwriteconfig6 --file kwinrc --group Plugins --key magnifierEnabled true ;;
*) echo "unknown EFFECT $EFFECT" >&2; exit 2 ;;
esac
kwriteconfig6 --file kwinrc --group Effect-zoom --key ZoomFactor 2
if [ -n "${MAG_DEPTH:-}" ]; then
	kwriteconfig6 --file kwinrc --group Effect-magnifier --key Depth "$MAG_DEPTH"
fi
