#!/bin/bash
# cases-lights-states.sh: the Lights entry in each state a person can meet, one fresh login each (queue row 602). Green: the entry
# installed (LIGHTS=1) and OpenRGB started by the edition's autostart with its SDK server (SESSION_SCRIPT=openrgb-session-server).
# The entry is at x 1740 in English and 1714 in Portuguese on the 1920x1080 output (the tray orders entries by translated name).
set -u
RC=$(dirname "$0")/run-case.sh
D="move:960,540 key:28 wait:2"
for lang in en pt; do
	LL=$([ $lang = en ] && echo en_US.UTF-8 || echo pt_BR.UTF-8)
	L=$([ $lang = en ] && echo 1740,1048 || echo 1714,1048)
	bash "$RC" green-$lang-ready OPENRGB=session LIGHTS=1 SESSION_SCRIPT=openrgb-session-server LOGIN_LANG=$LL "STEPS=wait:4 $D until-sdk:30 wait:5 shot:login sdk:sdk click:$L wait:2 shot:popup"
	bash "$RC" green-$lang-not-running OPENRGB=none LIGHTS=1 LOGIN_LANG=$LL "STEPS=wait:8 shot:login click:$L wait:2 shot:popup proc:proc"
done
bash "$RC" green-en-no-server OPENRGB=session LIGHTS=1 LOGIN_LANG=en_US.UTF-8 "STEPS=wait:4 $D wait:6 shot:login sdk:sdk click:1740,1048 wait:2 shot:popup"
bash "$RC" green-en-absent OPENRGB=absent LIGHTS=1 LOGIN_LANG=en_US.UTF-8 "STEPS=wait:8 shot:login sni:sni"
# No lights found: the entry is passive, so it waits under the tray's arrow (x 1768 once it has left the row), "Lights" at 1730,685
bash "$RC" green-en-no-lights OPENRGB=session LIGHTS=1 NO_DEVICES=1 SESSION_SCRIPT=openrgb-session-server LOGIN_LANG=en_US.UTF-8 \
	"STEPS=wait:4 $D until-sdk:20 wait:3 shot:login sdk:sdk click:1768,1048 wait:2 shot:hidden click:1730,685 wait:2 shot:popup"
