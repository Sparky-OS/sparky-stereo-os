#!/bin/bash
# Row 687 milestone 2: the guest roots, inside a ci687 container (root). Stage "pub": Debian testing with the published
# round r1208a pinned first, Stereo KWin, kscreen-doctor, the Display Settings page (kcmshell6 kcm_kscreen) and what it
# needs to open, Mesa, D-Bus, locales for the ten languages and fonts for ja, ko and zh. Stage "new": the same, then
# the row's staged packages for every package the root already has (apt's plan kept with its Inst and Remv lines).
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
stage=${1:?pub or new}
if [ "$stage" = pub ]; then
    cp /repo/sparky-stereo-repo.asc /etc/apt/trusted.gpg.d/sparky-stereo-repo.asc
    printf 'deb [signed-by=/etc/apt/trusted.gpg.d/sparky-stereo-repo.asc] file:/repo mashtabba main\n' > /etc/apt/sources.list.d/edition.list
    printf 'deb [signed-by=/usr/share/keyrings/deb-multimedia-keyring.pgp] https://www.deb-multimedia.org forky main non-free\n' > /etc/apt/sources.list.d/multimedia.list
    cp /run/dmo.pgp /usr/share/keyrings/deb-multimedia-keyring.pgp
    printf 'Package: *\nPin: release o=Sparky Stereo OS\nPin-Priority: 1001\n' > /etc/apt/preferences.d/edition
    apt-get -y update > /var/tmp/apt-update.log 2>&1
    apt-get -y --no-install-recommends install kwin-wayland libkscreen-bin kscreen kde-cli-tools plasma-integration \
        qml6-module-org-kde-desktop qt6-wayland mesa-libgallium libgl1-mesa-dri libegl-mesa0 dbus dbus-bin \
        sparky-stereo-problems python3 locales fonts-noto-cjk > /var/tmp/apt-install.log 2>&1
    printf '%s\n' 'en_US.UTF-8 UTF-8' 'pl_PL.UTF-8 UTF-8' 'pt_BR.UTF-8 UTF-8' 'fr_FR.UTF-8 UTF-8' 'de_DE.UTF-8 UTF-8' \
        'es_ES.UTF-8 UTF-8' 'ja_JP.UTF-8 UTF-8' 'ko_KR.UTF-8 UTF-8' 'zh_CN.UTF-8 UTF-8' 'zh_TW.UTF-8 UTF-8' > /etc/locale.gen
    locale-gen > /var/tmp/locale-gen.log 2>&1
    mkdir -p /etc/xdg/sparky-stereo-hardware /var/lib/dbus
else
    apt-get -y update > /var/tmp/apt-update-new.log 2>&1
    installed=$(dpkg-query -W -f '${Package} ${Status}\n' | awk '$4 == "installed" {print $1}')
    debs=()
    for d in /debs/*.deb; do
        p=$(dpkg-deb -f "$d" Package)
        grep -qx "$p" <<< "$installed" && debs+=("$d")
    done
    apt-get -s --no-install-recommends install "${debs[@]}" > /var/tmp/apt-plan-new.txt 2>&1
    echo "plan: $(grep -c '^Inst ' /var/tmp/apt-plan-new.txt) Inst, $(grep -c '^Remv ' /var/tmp/apt-plan-new.txt) Remv"
    grep -E '^(Inst|Remv) ' /var/tmp/apt-plan-new.txt
    apt-get -y --no-install-recommends install "${debs[@]}" > /var/tmp/apt-install-new.log 2>&1
    dpkg --audit > /var/tmp/dpkg-audit.txt 2>&1; echo "dpkg --audit: $(wc -c < /var/tmp/dpkg-audit.txt) bytes"
fi
dpkg-query -W -f '${Package}\t${Version}\n' > /etc/ci687-root-$stage.packages
grep -E '^(kwin|libkwin|kscreen|libkscreen|libkf6screen|plasma-wayland-protocols)' /etc/ci687-root-$stage.packages
