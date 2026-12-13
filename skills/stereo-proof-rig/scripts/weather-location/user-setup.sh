#!/bin/bash
# SPDX-License-Identifier: MIT
# USER_SETUP of the rows: the weather widget's own log categories, so a row shows which weather service each
# request went to (WeatherDataMonitor, IonControl and every source's category).
mkdir -p "$HOME/.config/QtProject"
printf '[Rules]\norg.kde.applets.weather.*.debug=true\nkde.dataengine.ion.*.debug=true\n' > "$HOME/.config/QtProject/qtlogging.ini"
