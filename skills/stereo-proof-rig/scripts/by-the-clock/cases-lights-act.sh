#!/bin/bash
# cases-lights-act.sh: the Lights entry driven as a person drives it, the lights read back after every act by an independent SDK
# client (openrgb-sdk.py state) (queue row 602). Places on the 1920x1080 output, read from the calibration captures: the entry at
# x 1740 (English) or 1714 (Portuguese: the tray orders entries by their translated names), in the pop-up the switch at 1488,663,
# the profiles Blue at 1483,746 and Red at 1483,772 while the hint "Choose a profile..." shows, Blue at 1483,720 and Red at 1483,746
# once a profile is remembered (the hint is gone and the list moves up), Open OpenRGB at 1891,631, Start OpenRGB (not running) at 1690,923.
# OpenRGB started from the pop-up raises its I2C warning in the container (no I2C nodes), which takes the focus and closes the pop-up:
# whether the warning comes first is a race, and a click on the entry toggles its pop-up, so: Escape on the pop-up (closes it if it
# is open), the warning dismissed if it is there, Escape again, then one click opens the pop-up fresh.
set -u
RC=$(dirname "$0")/run-case.sh
D="move:960,540 key:28 wait:2"
G="OPENRGB=session LIGHTS=1 SESSION_SCRIPT=openrgb-session-server"
bash "$RC" act-en $G LOGIN_LANG=en_US.UTF-8 "STEPS=wait:4 $D until-sdk:30 wait:5 click:1740,1048 wait:2 shot:a1-open sdk:s1-open click:1483,772 wait:3 shot:a2-red sdk:s2-red mo:mo click:1488,663 wait:3 shot:a3-off sdk:s3-off click:1488,663 wait:3 shot:a4-on sdk:s4-on click:1483,720 wait:3 shot:a5-blue sdk:s5-blue key:1 wait:1 mclick:1740,1048 wait:3 sdk:s6-middle-off shot:a6-middle-off rclick:1740,1048 wait:1 shot:a7-menu key:1 wait:1 kill:openrgb until-gone:20 wait:4 click:1740,1048 wait:2 shot:a8-not-running sdk:s8-not-running click:1690,923 until-sdk:60 wait:3 key:1 wait:1 $D key:1 wait:1 click:1740,1048 wait:3 shot:a9-started sdk:s9-started click:1488,663 wait:3 shot:a10-on-again sdk:s10-on-again click:1891,631 wait:8 shot:a11-open-openrgb windows:w11 proc:p11"
bash "$RC" act-pt $G LOGIN_LANG=pt_BR.UTF-8 "STEPS=wait:4 $D until-sdk:30 wait:5 click:1714,1048 wait:2 shot:a1-open sdk:s1-open click:1483,772 wait:3 shot:a2-red sdk:s2-red mo:mo click:1488,663 wait:3 shot:a3-off sdk:s3-off rclick:1714,1048 wait:1 shot:a7-menu key:1"
