#!/bin/bash
export XDG_DATA_HOME=/build/lnfcheck/share
rm -rf -- /build/lnfcheck
mkdir -p /build/lnfcheck/share/plasma/look-and-feel /build/lnfcheck/share/plasma/plasmoids
cp -r /src/shell/autotests/data/testlookandfeel /build/lnfcheck/share/plasma/look-and-feel/org.kde.plasma.testlookandfeel
cp -r /src/shell/autotests/data/testdesktop /build/lnfcheck/share/plasma/plasmoids/org.kde.plasma.testdesktop
command -v kpackagetool6 || ls /usr/bin | grep -i kpackage
kpackagetool6 -t Plasma/LookAndFeel -s org.kde.plasma.testlookandfeel 2>&1 | head
kpackagetool6 -t Plasma/Applet -s org.kde.plasma.testdesktop 2>&1 | head
kpackagetool6 -t Plasma/LookAndFeel --list 2>&1 | head
