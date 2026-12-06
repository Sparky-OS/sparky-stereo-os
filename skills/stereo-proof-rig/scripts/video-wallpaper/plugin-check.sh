#!/bin/bash
# SPDX-License-Identifier: MIT
# plugin-check.sh SRC (row 635, the first video wallpapers): the plugin's own ci/check.sh steps with Debian's Qt paths, on a copy of SRC.
# TESTS_FROM=DIR runs DIR's tests (and fixtures) against SRC's contents/ui: the red run of a new test on the old code.
set -uo pipefail
work=$(mktemp -d)
cp -r "${1:?plugin source}" "$work/src"
cd "$work/src"
if [ -n "${TESTS_FROM:-}" ]; then
	rm -rf tests && cp -r "$TESTS_FROM/tests" tests
fi
export QT_QPA_PLATFORM=offscreen
status=0
step() { printf '\n== %s\n' "$*"; }
step "metadata.json"
jq -e '.KPlugin.Id == "org.kde.video" and .KPackageStructure == "Plasma/Wallpaper"' metadata.json || status=1
step "qmllint"
bash tests/check-lint.sh || status=1
bash ci/lint.sh /usr/lib/qt6/bin/qmllint contents/ui/*.qml || status=1
step "QML unit tests"
/usr/lib/qt6/bin/qmltestrunner -input tests || status=1
step "kpackagetool6 install"
export XDG_DATA_HOME="$work/data"
kpackagetool6 --type Plasma/Wallpaper --install . && kpackagetool6 --type Plasma/Wallpaper --list | grep -qx 'org.kde.video' \
	&& test -f "$XDG_DATA_HOME/plasma/wallpapers/org.kde.video/contents/ui/ShippedVideos.qml" -o -z "$(ls contents/ui/ShippedVideos.qml 2>/dev/null)" || status=1
step "exit $status"
rm -rf "$work"
exit $status
