#!/bin/bash
# SPDX-License-Identifier: MIT
# USER_SETUP of the Advanced Weather Widget rows, before the person's first login: the log categories that name each
# location tier (the widget's own lines go through QML's console, category js; Qt Positioning's GeoClue 2 and NMEA
# plugins log under qt.positioning.*), and, for WIDGET=author, the author's unchanged release installed as a person
# installs a widget from a folder (~/.local/share/plasma/plasmoids/ID), from WIDGET_DIR.
set -eu
mkdir -p "$HOME/.config/QtProject"
printf '[Rules]\njs.debug=true\nqml.debug=true\nqt.positioning.*.debug=true\n' > "$HOME/.config/QtProject/qtlogging.ini"
# WIDGET_INSTALL=1: a fork tree in WIDGET_DIR installed the same way (a build of the fork's branch over its package)
if [ "${WIDGET:-}" = author ] || [ "${WIDGET_INSTALL:-0}" = 1 ]; then
	id=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' "$WIDGET_DIR/metadata.json")
	mkdir -p "$HOME/.local/share/plasma/plasmoids"
	rm -rf "${HOME:?}/.local/share/plasma/plasmoids/$id"
	cp -r "$WIDGET_DIR" "$HOME/.local/share/plasma/plasmoids/$id"
	rm -rf "$HOME/.local/share/plasma/plasmoids/$id/.git"
fi
