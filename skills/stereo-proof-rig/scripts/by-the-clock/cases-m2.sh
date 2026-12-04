#!/bin/bash
# cases-m2.sh GROUP...: the proofs of queue row 602's milestone 2 in Plasma logins of the rig (IMAGE tray602-rig:m2: the published
# set, strace and the ten languages' locales). Groups: langs (the Lights entry ready and not running, pop-up and tooltip, and the
# Graphics card entry, in each of the ten languages), nolights (pt_BR: the entry under the arrow with no lights), switch (OpenRGB's SDK
# server switched off in the entry's settings, kept across logins, switched on again from the entry), login (lights at login: on
# with a profile, off, and the first login before any profile exists, each across two logins), lact (the Graphics card entry: LACT
# absent, its service stopped, the account outside the socket's group, two cards, a profile chosen), entries (one Hardware entry
# chosen in the settings and back), offagain (lights off at the end of a session put back off at the next login, on lights OpenRGB reads as black and on lights it reads), tooltip (the tooltip rule's control: Plasma's own Audio Volume entry beside the Lights entry), starts (Start LACT's service and Start OpenRGB when the start does not happen: said in the pop-up), pidexit (OpenRGB's end seen through a pidfd, no /proc in between), tray (the entry hidden and disabled in the System Tray's own settings and back; OpenRGB's own
# icon hidden and back), ownstart (an account's own OpenRGB autostart entry without --server: the pop-up and the settings say so), a10 (no lights, OpenRGB not started, two cards), install (logins from the images install-proof.sh made by apt: red, green, upgrade), red (m1's entry, RED_DIR: the switch and the lights at login, for the comparison).
# A tooltip needs the pointer to enter the entry and stay: every at-move comes after a move away (after a click the pointer is already
# there), and at-move holds KWin's fake pointer in the background for the shot (session.sh, HOVER_MS). After an entry's pop-up
# closed, the first hover over it showed no tooltip, however long the pointer had been away (1 s or 7 s) or stayed; the second hover
# did. Plasma's own Audio Volume entry does the same (group tooltip, the control), so it is the tray's, not the entries'; once, the
# first hover showed it where the entry's tooltip text had changed in between. So every tooltip shot comes after one hover of its own.
# Places that do not move with the language come from the English captures (1920x1080): the entry's settings window has the
# server's box at 920,396, "One Hardware entry" at 920,306, "One entry for each job" at 920,276 and OK at 1132,818; the System
# Tray's settings have their search field at 1200,404, the first entry row's visibility box at 1086,484 and OK at 1132,818;
# in the Graphics card pop-up with one card, LACT's second profile at 1481,821 and Open LACT at 1890,637. Entries move with the language and with the
# entries around them, so they are found (locate:ICON) before each click. Menus are driven by keys (Up from the bottom: the
# entry's own "Configure ..." is the last item; Down from the top), which do not depend on the language.
# Env as run-case.sh, plus GREEN_DIR (the entries under test: a DESTDIR install, or the staged packages unpacked), GREEN_SESSION_SCRIPT
# (the hardware layer's openrgb-session under test, in SESSION_SCRIPT_DIR), RED_DIR (milestone 1's entry), FIXTURE_NOPROFILES
# (OpenRGB.json with no profiles/), FIXTURE_AUTOSTART (OpenRGB.json with OpenRGB's own Start at Login on).
set -u
RC=$(dirname "$0")/run-case.sh
PREFIX=${PREFIX:-tray602}
export LIGHTS_DIR=${GREEN_DIR:?the m2 build}
D="move:960,540 key:28 wait:2"
G=(LIGHTS=1 SESSION_SCRIPT=${GREEN_SESSION_SCRIPT:-openrgb-session-m2})
UP=103; DOWN=108; ENTER=28; ESC=1
for group in "$@"; do
case "$group" in
langs)
	for lang in en_US pl_PL pt_BR fr_FR de_DE es_ES ja_JP ko_KR zh_CN zh_TW; do
		bash "$RC" "lang-$lang" "${G[@]}" OPENRGB=session LACT=1 LACT_PROFILES="Quiet Gaming" LOGIN_LANG=$lang.UTF-8 \
			"STEPS=wait:4 $D until-sdk:30 wait:6 locate:lights at-click:lights wait:3 shot:ready key:$ESC wait:1 move:960,700 wait:2 at-move:lights wait:3 move:960,700 wait:7 at-move:lights wait:3 shot:tooltip-ready move:960,700 wait:1 kill:openrgb until-gone:20 wait:5 locate:lights at-click:lights wait:3 shot:notrunning key:$ESC wait:1 move:960,700 wait:2 at-move:lights wait:3 move:960,700 wait:7 at-move:lights wait:3 shot:tooltip-notrunning move:960,700 wait:1 locate:graphicscard at-click:graphicscard wait:3 shot:card key:$ESC wait:1 move:960,700 wait:2 at-move:graphicscard wait:3 move:960,700 wait:7 at-move:graphicscard wait:3 shot:tooltip-card mo:mo"
	done ;;
nolights)
	bash "$RC" nolights-pt "${G[@]}" OPENRGB=session NO_DEVICES=1 LOGIN_LANG=pt_BR.UTF-8 \
		"STEPS=wait:4 $D until-sdk:30 wait:8 shot:login locate:arrow at-click:arrow wait:3 shot:expanded click:1747,685 wait:3 shot:popup sdk:sdk" ;;
a10)
	# a computer like the A10: OpenRGB on the image, no lights, so Hardware Setup left no mark and nothing starts OpenRGB at login
	# (the Lights entry waits under the arrow, "not running"); LACT with two cards
	bash "$RC" a10-like "${G[@]}" OPENRGB=none LACT=2 LACT_PROFILES="Quiet Gaming" LOGIN_LANG=en_US.UTF-8 \
		"STEPS=wait:4 $D wait:12 shot:login locate:graphicscard at-click:graphicscard wait:3 shot:card key:$ESC wait:1 locate:arrow at-click:arrow wait:3 shot:expanded" ;;
switch)
	bash "$RC" switch "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 \
		"STEPS=wait:4 $D until-sdk:30 wait:6 proc:proc1 locate:lights at-rclick:lights wait:2 key:$UP wait:1 key:$ENTER wait:6 shot:settings-before click:920,396 wait:1 shot:settings-unticked click:1132,818 wait:3 cfg:after-ok" \
		"STEPS2=wait:4 $D wait:12 proc:proc2 sdk:sdk2 locate:lights at-click:lights wait:3 shot:serveroff key:$ESC wait:1 move:960,700 wait:2 at-move:lights wait:3 move:960,700 wait:7 at-move:lights wait:3 shot:tooltip-serveroff move:960,700 wait:1 locate:lights at-rclick:lights wait:2 shot:menu-serveroff key:$DOWN wait:1 key:$ENTER wait:2 cfg:after-switch" \
		"STEPS3=wait:4 $D until-sdk:30 wait:6 proc:proc3 sdk:sdk3 locate:lights at-click:lights wait:3 shot:ready3" ;;
login)
	# on with a profile: Red from the entry's menu (Down twice: "Lights on" is disabled while no profile is remembered), then a new login
	bash "$RC" login-on "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 \
		"STEPS=wait:4 $D until-sdk:30 wait:6 settings:s0 sdk:sdk0 locate:lights at-rclick:lights wait:2 key:$DOWN wait:1 key:$DOWN wait:1 key:$ENTER wait:6 sdk:sdk1 cfg:c1 settings:s1" \
		"STEPS2=wait:4 $D until-sdk:30 wait:10 sdk:sdk2 cfg:c2 settings:s2 locate:lights at-click:lights wait:3 shot:popup2"
	# off: Red, then the lights off from the menu's "Lights on" (Down once), then a new login
	bash "$RC" login-off "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 \
		"STEPS=wait:4 $D until-sdk:30 wait:6 locate:lights at-rclick:lights wait:2 key:$DOWN wait:1 key:$DOWN wait:1 key:$ENTER wait:6 sdk:sdk1 settings:s1 locate:lights at-rclick:lights wait:2 key:$DOWN wait:1 key:$ENTER wait:6 sdk:sdk2 cfg:c2 settings:s2" \
		"STEPS2=wait:4 $D until-sdk:30 wait:10 sdk:sdk3 cfg:c3 settings:s3 locate:lights at-click:lights wait:3 shot:popup3"
	# the first login before any profile exists, then a second
	FIXTURE=${FIXTURE_NOPROFILES:?} bash "$RC" login-first "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 \
		"STEPS=wait:4 $D until-sdk:30 wait:10 sdk:sdk1 cfg:c1 settings:s1 locate:lights at-click:lights wait:3 shot:popup1" \
		"STEPS2=wait:4 $D until-sdk:30 wait:10 sdk:sdk2 cfg:c2 settings:s2"
	# the option: OpenRGB's own "Load Profile on Open" decides; the entry writes nothing there
	bash "$RC" login-option "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 PRECONFIG="sparkystereolightsrc:OpenRGB:LightsAtLogin:openrgb" \
		"STEPS=wait:4 $D until-sdk:30 wait:6 settings:s0 locate:lights at-rclick:lights wait:2 key:$DOWN wait:1 key:$DOWN wait:1 key:$ENTER wait:6 sdk:sdk1 cfg:c1 settings:s1" \
		"STEPS2=wait:4 $D until-sdk:30 wait:10 sdk:sdk2 cfg:c2 settings:s2" ;;
offagain)
	# off put back at login. OpenRGB starts every device black (RGBController::SetupColors) and most of its drivers never read
	# the lights' own colours, so its debug devices, black at start, stand for such lights: in the second login a watcher
	# (EARLY2 watch:) connects as soon as the server lists the devices, before the session is ready for steps and before the
	# entry can act (it waits 3 s after reading them), and records every notice: the entry turning the lights off shows as
	# notices. offagain-read-*: lights whose colours OpenRGB does read, stood in for by a colour set through the SDK at that
	# same moment (EARLY2 set:): green ends black.
	# Green: this build; red: m1's entry, which keeps nothing; OFFAGAIN_BEFORE_DIR: an earlier 0.2.0 build (4930c77fca in row
	# 602), which acted only on colours OpenRGB showed lit and kept an unread black as "off".
	L1="STEPS=wait:4 $D until-sdk:30 wait:6 locate:lights at-rclick:lights wait:2 key:$DOWN wait:1 key:$DOWN wait:1 key:$ENTER wait:6 at-rclick:lights wait:2 key:$DOWN wait:1 key:$ENTER wait:6 sdk:sdk1 cfg:c1 settings:s1"
	for which in green red before; do
		case $which in
		green) E=("${G[@]}"); dir=$GREEN_DIR ;;
		red) E=(LIGHTS=1 SESSION_SCRIPT=openrgb-session-server); dir=${RED_DIR:?} ;;
		before) [ -n "${OFFAGAIN_BEFORE_DIR:-}" ] || continue; E=("${G[@]}"); dir=$OFFAGAIN_BEFORE_DIR ;;
		esac
		LIGHTS_DIR=$dir bash "$RC" "offagain-$which" "${E[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 EARLY2=watch:40 "$L1" \
			"STEPS2=wait:4 $D until-sdk:30 wait:6 sdk:sdk2 cfg:c2 settings:s2"
		LIGHTS_DIR=$dir bash "$RC" "offagain-read-$which" "${E[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 EARLY2=set:00ff00,watch:40 "$L1" \
			"STEPS2=wait:4 $D until-sdk:30 wait:6 sdk:sdk2 cfg:c2 settings:s2"
	done ;;
starts)
	# a start the person asks for that does not happen is said. Start LACT's service: systemctl exits 1 in the rig (no systemd), as
	# it does on a computer when the administrator's password is not given or the unit fails. Start OpenRGB: the OpenRGB the entry
	# started dies at once, before its server can answer (reap:, SIGKILL as soon as it appears; a kill a second later came after the
	# server had answered, which is a start). STARTS_BEFORE_DIR: a build to run the same steps on (*-before).
	# Each pop-up is then closed and opened again: the failed start is still said. The two buttons, English captures: Start LACT's
	# service at 1690,932, Start OpenRGB at 1690,923.
	for which in green before; do
		case $which in
		green) dir=$GREEN_DIR; sfx= ;;
		before) [ -n "${STARTS_BEFORE_DIR:-}" ] || continue; dir=$STARTS_BEFORE_DIR; sfx=-before ;;
		esac
		LIGHTS_DIR=$dir bash "$RC" "starts-lact$sfx" "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 \
			"STEPS=wait:4 $D until-sdk:30 wait:6 locate:graphicscard at-click:graphicscard wait:3 shot:popup click:1690,932 wait:5 shot:failed wait:32 shot:later key:$ESC wait:1 locate:graphicscard at-click:graphicscard wait:3 shot:reopened proc:proc"
		LIGHTS_DIR=$dir bash "$RC" "starts-openrgb$sfx" "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 \
			"STEPS=wait:4 $D until-sdk:30 wait:6 kill:openrgb until-gone:20 wait:5 locate:lights at-click:lights wait:3 shot:notrunning reap:8 click:1690,923 wait:6 shot:ended-asis key:$ESC wait:1 locate:lights at-click:lights wait:3 shot:ended proc:proc"
	done ;;
pidexit)
	# OpenRGB started by hand without its server on a computer with no mark: its own icon registering is an event, so the entry
	# reads /proc once and shows "without its server" by the clock; then 70 s measured with nobody touching it (no /proc reads),
	# then OpenRGB ends: the pidfd wakes the entry, which moves under the arrow ("not running", nothing starts OpenRGB here).
	# PIDEXIT_DIR: another build to run the same steps on (the case is pidexit-before)
	bash "$RC" pidexit "${G[@]}" OPENRGB=none STRACE=1 LOGIN_LANG=en_US.UTF-8 \
		"STEPS=wait:4 $D wait:8 locate:lights shot:before run:openrgb-plain wait:25 locate:lights shot:noserver move:300,300 wait:2 measure:70 kill:openrgb until-gone:20 wait:5 locate:lights shot:gone"
	if [ -n "${PIDEXIT_DIR:-}" ]; then
		LIGHTS_DIR=$PIDEXIT_DIR bash "$RC" pidexit-before "${G[@]}" OPENRGB=none STRACE=1 LOGIN_LANG=en_US.UTF-8 \
			"STEPS=wait:4 $D wait:8 locate:lights shot:before run:openrgb-plain wait:25 locate:lights shot:noserver move:300,300 wait:2 measure:70 kill:openrgb until-gone:20 wait:5 locate:lights shot:gone"
	fi ;;
lact)
	bash "$RC" lact-absent "${G[@]}" OPENRGB=session LACT=absent LOGIN_LANG=en_US.UTF-8 "STEPS=wait:4 $D until-sdk:30 wait:6 shot:login locate:arrow at-click:arrow wait:3 shot:expanded"
	bash "$RC" lact-stopped "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 "STEPS=wait:4 $D until-sdk:30 wait:6 locate:graphicscard at-click:graphicscard wait:3 shot:popup key:$ESC wait:1 move:960,700 wait:2 at-move:graphicscard wait:3 move:960,700 wait:7 at-move:graphicscard wait:3 shot:tooltip"
	bash "$RC" lact-noaccess "${G[@]}" OPENRGB=session LACT=1 LACT_ACCESS=out LOGIN_LANG=en_US.UTF-8 "STEPS=wait:4 $D until-sdk:30 wait:6 lact:lact locate:graphicscard at-click:graphicscard wait:3 shot:popup key:$ESC wait:1 move:960,700 wait:2 at-move:graphicscard wait:3 move:960,700 wait:7 at-move:graphicscard wait:3 shot:tooltip"
	bash "$RC" lact-one "${G[@]}" OPENRGB=session LACT=1 LACT_PROFILES="Quiet Gaming" LOGIN_LANG=en_US.UTF-8 "STEPS=wait:4 $D until-sdk:30 wait:6 lact:lact0 locate:graphicscard at-click:graphicscard wait:3 shot:popup click:1481,821 wait:4 lact:lact1 shot:chosen click:1890,637 wait:6 proc:proc-open windows:windows-open shot:open key:$ESC"
	bash "$RC" lact-two "${G[@]}" OPENRGB=session LACT=2 LACT_PROFILES="Quiet Gaming" LOGIN_LANG=en_US.UTF-8 "STEPS=wait:4 $D until-sdk:30 wait:6 lact:lact locate:graphicscard at-click:graphicscard wait:3 shot:popup key:$ESC wait:1 move:960,700 wait:2 at-move:graphicscard wait:3 move:960,700 wait:7 at-move:graphicscard wait:3 shot:tooltip"
	bash "$RC" lact-two-pt "${G[@]}" OPENRGB=session LACT=2 LACT_PROFILES="Quiet Gaming" LOGIN_LANG=pt_BR.UTF-8 "STEPS=wait:4 $D until-sdk:30 wait:6 locate:graphicscard at-click:graphicscard wait:3 shot:popup" ;;
entries)
	# A, the default, then B chosen in the Lights entry's settings (it applies at once), then A again from the Hardware entry's settings
	bash "$RC" entries "${G[@]}" OPENRGB=session LACT=1 LACT_PROFILES="Quiet Gaming" LOGIN_LANG=en_US.UTF-8 \
		"STEPS=wait:4 $D until-sdk:30 wait:6 shot:a cfg:c-a locate:lights at-rclick:lights wait:2 key:$UP wait:1 key:$ENTER wait:6 click:920,306 wait:1 shot:settings-b click:1132,818 wait:4 shot:b cfg:c-b locate:hardware at-click:hardware wait:3 shot:b-popup key:$ESC wait:1 move:960,700 wait:2 at-move:hardware wait:3 move:960,700 wait:7 at-move:hardware wait:3 shot:b-tooltip move:960,700 wait:1 at-rclick:hardware wait:2 key:$UP wait:1 key:$ENTER wait:6 click:920,276 wait:1 click:1132,818 wait:4 shot:a-again cfg:c-a-again" \
		"STEPS2=wait:4 $D until-sdk:30 wait:6 shot:a-next-login cfg:c-next" ;;
tray)
	# the System Tray's own settings: search the entry's name, open its row's box and click the choice (the box's keys did not
	# move it: measured, Apply stayed grey), OK. Places from the English captures: box 1086,484; in its list "Show when
	# relevant" 1080,520, "Show only in popup" 1080,582, "Never show (disabled)" 1080,611; OK 1132,818; the search 1200,404
	OPEN="locate:arrow at-rclick:arrow wait:2 key:$DOWN wait:1 key:$ENTER wait:6 click:1200,404 wait:1"
	LIGHTS="key:38 key:23 key:34 key:35 key:20 key:31 wait:2"
	ORGB="key:24 key:25 key:18 key:49 key:19 key:34 key:48 wait:2"
	BOX="click:1086,484 wait:2"
	OK="click:1132,818 wait:4"
	bash "$RC" tray "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 \
		"STEPS=wait:4 $D until-sdk:30 wait:6 shot:shown \
$OPEN $LIGHTS shot:traycfg $BOX shot:traycfg-box click:1080,582 wait:1 shot:traycfg-hidden $OK shot:hidden locate:arrow at-click:arrow wait:3 shot:hidden-expanded key:$ESC wait:1 \
$OPEN $LIGHTS $BOX shot:traycfg-box2 click:1080,611 wait:1 shot:traycfg-disabled $OK shot:disabled locate:arrow at-click:arrow wait:3 shot:disabled-expanded key:$ESC wait:1 \
$OPEN $LIGHTS $BOX shot:traycfg-box3 click:1080,520 wait:1 shot:traycfg-back $OK shot:back \
$OPEN $ORGB $BOX shot:traycfg-box4 click:1080,582 wait:1 shot:traycfg-openrgb-hidden $OK shot:openrgb-hidden locate:arrow at-click:arrow wait:3 shot:openrgb-hidden-expanded key:$ESC wait:1 \
$OPEN $ORGB $BOX click:1080,520 wait:1 shot:traycfg-openrgb-back $OK shot:openrgb-back" ;;
tooltip)
	# the control for the tooltip rule above: Plasma's own Audio Volume entry (templates/volume.png, cut from an English capture)
	# against the Lights entry, each hovered before any pop-up, then twice after its pop-up, and the volume once more after a
	# second pop-up; 7 s away before each hover. Shots v0 l0 (before), v1 l1 (first hover after), v2 l2 (second), v3.
	H="move:960,700 wait:7"
	bash "$RC" tooltip "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 \
		"STEPS=wait:4 $D until-sdk:30 wait:6 locate:volume locate:lights $H at-move:volume wait:3 shot:v0 $H at-move:lights wait:3 shot:l0 move:960,700 wait:1 at-click:volume wait:3 shot:vpop key:$ESC wait:1 $H at-move:volume wait:3 shot:v1 $H at-move:volume wait:3 shot:v2 move:960,700 wait:1 at-click:lights wait:3 shot:lpop key:$ESC wait:1 $H at-move:lights wait:3 shot:l1 $H at-move:lights wait:3 shot:l2 move:960,700 wait:1 at-click:volume wait:3 shot:vpop2 key:$ESC wait:1 $H at-move:volume wait:3 shot:v3" ;;
install)
	# the packages as apt installed them (install-proof.sh): no copied files, the hardware layer's own start script and autostart;
	# red: hardware 0.1.50 (OpenRGB without its server); green: 0.1.53; upgrade: red after apt upgraded the hardware layer
	for img in red green upgrade; do
		IMAGE=$PREFIX-rig:$img bash "$RC" "install-$img" OPENRGB=session LACT=1 LACT_PROFILES="Quiet Gaming" LOGIN_LANG=en_US.UTF-8 \
			"STEPS=wait:4 $D until-sdk:30 wait:6 proc:proc sdk:sdk locate:lights at-click:lights wait:3 shot:lights key:$ESC wait:1 locate:graphicscard at-click:graphicscard wait:3 shot:card key:$ESC wait:1 cfg:cfg"
	done ;;
ownstart)
	# OpenRGB's own "Start at Login" (settings group AutoStart; OpenRGB rewrites ~/.config/autostart/OpenRGB.desktop from it at
	# every start of its window and deletes it when that is off): on, without --server, as a person may have it (FIXTURE_AUTOSTART:
	# OpenRGB.json with AutoStart enabled, the file as OpenRGB writes it); the hardware layer's start leaves OpenRGB to it, so the
	# switch cannot act. Then an entry the person made under another name. The pop-up and the settings page say which start it is
	# and where --server goes. OWNSTART_RED_DIR: an earlier build, which says neither.
	F=/home/person/.config/autostart/OpenRGB.desktop
	OWN="$F:Desktop Entry:Categories:Utility;;$F:Desktop Entry:Comment:OpenRGB 1.0;$F:Desktop Entry:Icon:OpenRGB;$F:Desktop Entry:Name:OpenRGB;$F:Desktop Entry:StartupNotify:true;$F:Desktop Entry:Terminal:false;$F:Desktop Entry:Type:Application;$F:Desktop Entry:Exec:/usr/bin/openrgb --startminimized"
	M=/home/person/.config/autostart/my-openrgb.desktop
	MINE="$M:Desktop Entry:Type:Application;$M:Desktop Entry:Name:My OpenRGB;$M:Desktop Entry:Exec:/usr/bin/openrgb --startminimized"
	S="STEPS=wait:4 $D wait:14 proc:proc locate:lights at-click:lights wait:3 shot:popup key:$ESC wait:1 locate:lights at-rclick:lights wait:2 key:$UP wait:1 key:$ENTER wait:6 shot:settings"
	FIXTURE=${FIXTURE_AUTOSTART:?} bash "$RC" ownstart "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 PRECONFIG="$OWN" "$S"
	FIXTURE=$FIXTURE_AUTOSTART bash "$RC" ownstart-pt "${G[@]}" OPENRGB=session LOGIN_LANG=pt_BR.UTF-8 PRECONFIG="$OWN" "$S"
	bash "$RC" ownstart-mine "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 PRECONFIG="$MINE" "$S"
	if [ -n "${OWNSTART_RED_DIR:-}" ]; then
		FIXTURE=$FIXTURE_AUTOSTART LIGHTS_DIR=$OWNSTART_RED_DIR bash "$RC" ownstart-red "${G[@]}" OPENRGB=session LOGIN_LANG=en_US.UTF-8 PRECONFIG="$OWN" "$S"
	fi ;;
red)
	# m1's entry (RED_DIR) and its start script (always --server): the switch written off is not read; nothing kept across logins
	LIGHTS_DIR=${RED_DIR:?the m1 build} bash "$RC" switch-red LIGHTS=1 SESSION_SCRIPT=openrgb-session-server OPENRGB=session LOGIN_LANG=en_US.UTF-8 \
		PRECONFIG="sparkystereolightsrc:OpenRGB:Server:false" "STEPS=wait:4 $D until-sdk:30 wait:6 proc:proc1 sdk:sdk1"
	LIGHTS_DIR=$RED_DIR bash "$RC" login-on-red LIGHTS=1 SESSION_SCRIPT=openrgb-session-server OPENRGB=session LOGIN_LANG=en_US.UTF-8 \
		"STEPS=wait:4 $D until-sdk:30 wait:6 settings:s0 locate:lights at-rclick:lights wait:2 shot:menu1 key:$DOWN wait:1 key:$DOWN wait:1 key:$ENTER wait:6 sdk:sdk1 settings:s1" \
		"STEPS2=wait:4 $D until-sdk:30 wait:10 sdk:sdk2 settings:s2" ;;
*) echo "unknown group $group" >&2 ;;
esac
done
