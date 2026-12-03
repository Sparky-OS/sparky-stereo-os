#!/bin/bash
# cases-reconcile.sh: what a person has by the clock today, on the published set (queue row 602). One fresh login per case.
# Env as run-case.sh (env.sh of the lane). OpenRGB's I2C warning (the container has no I2C bus nodes) is dismissed first, as a
# person would: the pointer on the dialog, Enter.
set -u
RC=$(dirname "$0")/run-case.sh
D="move:960,540 key:28 wait:2"
bash "$RC" red-openrgb-en OPENRGB=session LOGIN_LANG=en_US.UTF-8 "STEPS=wait:4 $D shot:login sni:sni rclick:1710,1048 wait:1 shot:menu key:1 wait:1 click:1710,1048 wait:2 shot:leftclick windows:w-left snimenu:openrgb:Show/Hide wait:3 shot:window windows:w-window key:56+62 wait:3 shot:closed proc:after-close sni:sni-after-close"
bash "$RC" red-openrgb-pt OPENRGB=session LOGIN_LANG=pt_BR.UTF-8 "STEPS=wait:4 $D shot:login sni:sni rclick:1710,1048 wait:1 shot:menu key:1"
bash "$RC" red-openrgb-not-running OPENRGB=none LOGIN_LANG=en_US.UTF-8 "STEPS=wait:6 shot:login sni:sni proc:proc"
bash "$RC" red-others OPENRGB=none LACT=1 LOGIN_LANG=en_US.UTF-8 "STEPS=wait:4 run:lact-gui wait:12 shot:lact sni:sni-lact windows:w-lact run:coolercontrol wait:15 shot:coolercontrol sni:sni-coolercontrol windows:w-coolercontrol run:corectrl wait:12 shot:corectrl sni:sni-corectrl windows:w-corectrl proc:proc"
