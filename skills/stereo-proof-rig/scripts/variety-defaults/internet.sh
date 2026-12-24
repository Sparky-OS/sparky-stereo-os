# internet.sh (SCENARIO): the wallpaper and browser defaults in one login: a new account's defaults (the look's
# tests/internet-defaults/check.py, mounted at /look, with KDE's own answer from media-probe --defaults, mounted at /probe)
# beside this row's: every desktop's type and Folder View arrangement. Run as the person in the session's environment
# (session_run, plasmashell's). Made to finish inside the row's 60 s.
types="x-scheme-handler/http x-scheme-handler/https text/html application/xhtml+xml application/x-bittorrent x-scheme-handler/magnet"
sleep 6
# shellcheck disable=SC2086
session_run /probe/media-probe --defaults $types > "$CASE/defaults.tsv" 2> "$CASE/defaults.err"
: > "$CASE/queries.tsv"
for t in $types; do printf 'xdg-mime\t%s\t%s\n' "$t" "$(session_run xdg-mime query default "$t" 2>/dev/null)" >> "$CASE/queries.tsv"; done
printf 'xdg-settings\tget\t%s\n' "$(session_run xdg-settings get default-web-browser 2>/dev/null)" >> "$CASE/queries.tsv"
printf 'xdg-settings\tcheck\t%s\n' "$(session_run xdg-settings check default-web-browser sparky-stereo-browser.desktop 2>/dev/null)" >> "$CASE/queries.tsv"
printf 'kdeglobals\tBrowserApplication\t%s\n' "$(session_run kreadconfig6 --group General --key BrowserApplication 2>/dev/null)" >> "$CASE/queries.tsv"
python3 -I /look/tests/internet-defaults/check.py "$CASE/defaults.tsv" "$CASE/queries.tsv" /etc/xdg/kde-mimeapps.list > "$CASE/internet-check.txt" 2>&1
mark "internet check exit $?: $(tail -1 "$CASE/internet-check.txt")"
plasma_js "for (let d of desktops()) { d.currentConfigGroup = ['General']; print('id=' + d.id + ' screen=' + d.screen + ' type=' + d.wallpaperPlugin + ' arrangement=' + d.readConfig('arrangement') + ';'); }" > "$CASE/desktops-at-login.txt"
mark "desktops $(tr -d '\n' < "$CASE/desktops-at-login.txt" | head -c 300)"
