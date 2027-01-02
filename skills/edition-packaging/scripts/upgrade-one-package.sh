#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright 2026 Daniel Campos Ramos
# Does an upgrade of one package, asked for alone, bring along the other package it needs?
# Run as root inside a throwaway container that is a machine on the published round, its apt sources set (never on a real machine: it adds an archive).
#   upgrade-one-package.sh PROGRAM NEEDED STAGE RELEASE [real]
#   PROGRAM  the package asked for          NEEDED  the one that must come along, at the stage's version
#   STAGE    a folder with the new .debs    RELEASE the published tree's Release file (its Origin is what the edition's pin looks for)
#   real     after the plans: that upgrade for real, then the rest of the stage
# The last line is "UPGRADE OK" or says what is not right; the exit status agrees with it.
set -uo pipefail
[ -f /.dockerenv ] || { echo "only inside a throwaway container" >&2; exit 2; }
program=${1:?the package} needed=${2:?the package that must come along} stage=${3:?the stage} release=${4:?a Release file} way=${5:-plan}
export DEBIAN_FRONTEND=noninteractive LC_ALL=C
T=$(mktemp -d); chmod 755 "$T"; mkdir "$T/flat"
plan() { # NAME APT-GET ARGUMENTS
	local n=$1 e; shift
	apt-get -s "$@" >"$T/$n" 2>&1; e=$?
	echo "apt-get -s $*: exit $e"; echo $e >"$T/$n.exit"
	grep -E '^(Inst|Remv|E:|[0-9]+ upgraded)|kept back|deferred' "$T/$n" | cut -c1-190
	echo "Inst lines: $(grep -c ^Inst "$T/$n"), Remv lines: $(grep -c ^Remv "$T/$n"), kept back: $(grep -c 'kept back' "$T/$n")"
}
show() { dpkg-query -W -f '${Package} ${Version}\n' "$program" "$needed"; }
update() { apt-get update 2>&1 | grep -E '^(E|W):'; }
echo "== 1 the machine before"; update; show
echo "== 2 the published round alone: no Inst line, or it is another machine"; plan before dist-upgrade
find "$stage" -name '*.deb' ! -name '*-dbgsym_*' ! -name '*-lc-hr_*' -exec ln -sf -t "$T/flat" {} +
(
	cd "$T/flat" || exit
	for f in *.deb; do
		dpkg-deb -f "$f" | sed '/^$/d'
		printf 'Filename: ./%s\nSize: %s\nSHA256: %s\n\n' "$f" "$(stat -Lc %s "$f")" "$(sha256sum <"$f" | cut -d' ' -f1)"
	done >Packages
	{
		grep -E '^(Origin|Label|Suite|Codename):' "$release"
		echo "Date: $(date -Ru | sed 's/+0000/UTC/')"
		printf 'SHA256:\n %s %s Packages\n' "$(sha256sum <Packages | cut -d' ' -f1)" "$(stat -c %s Packages)"
	} >Release
)
echo "deb [trusted=yes] file:$T/flat ./" >/etc/apt/sources.list.d/stage.list; update
version() { awk -v p="$1" '/^Package:/ {on = $2 == p} on && /^Version:/ {print $2; exit}' "$T/flat/Packages"; }
new=$(version "$program") want=$(version "$needed")
echo "== 3 only $program is asked for ($new; the stage's $needed is $want)"
for r in Depends Recommends Breaks; do v=$(dpkg-deb -f "$T/flat/${program}"_*.deb $r | tr ',' '\n' | grep -F "$needed"); [ -z "$v" ] || echo "$r:$v"; done
plan alone install "$program"
has() { grep "^Inst $1 " "$T/alone" | grep -qF "($2 "; }
has "$program" "$new" && has "$needed" "$want" && along=yes || along=no
echo "$needed comes along: $along"
echo "== 4 upgrade and dist-upgrade"; plan upgrade upgrade; plan dist dist-upgrade
held=$(cat "$T"/alone "$T"/upgrade "$T"/dist | grep -c 'kept back') gone=$(cat "$T"/alone "$T"/upgrade "$T"/dist | grep -c ^Remv)
failed=$(cat "$T"/*.exit | grep -vc '^0$') other=$(grep -c ^Inst "$T/before") real="not run"
if [ "$way" = real ]; then
	echo "== 5 for real, only $program asked for"; apt-get -y install "$program" >"$T/up" 2>&1; e=$?
	echo "exit $e"; grep -E '^(E:|dpkg: |Removing)' "$T/up"; show
	[ $e = 0 ] && [ "$(dpkg-query -W -f '${Version}' "$needed")" = "$want" ] && real=yes || real=no
	echo "== 6 the rest of the stage"; apt-get -y dist-upgrade >"$T/up2" 2>&1; e=$?
	echo "exit $e"; grep -E '^(E:|dpkg: |Removing)' "$T/up2"; dpkg --audit; a=$?; apt-get check >/dev/null 2>&1; c=$?
	echo "dpkg --audit exit $a, apt-get check exit $c"; [ $e$a$c = 000 ] || real=no
fi
if [ $along = yes ] && [ "$held$gone$failed$other" = 0000 ] && [ "$real" != no ]; then
	echo "UPGRADE OK (for real: $real)"
else
	echo "UPGRADE NOT RIGHT: $needed comes along: $along; kept back $held; Remv $gone; plans that failed $failed; Inst lines before the stage $other; for real: $real"
	exit 1
fi
