# scenario-clickdiag.sh, sourced by session.sh: where Online Accounts' "Google" row is when a second account is added.
# One account first (as oa_signin does), then System Settings again: every half second for six seconds the showing
# "Google" and "Nextcloud" rows' extents (window and screen) and a picture; then one click with the pointer moved there
# from elsewhere, and what opened.
. /lane/oa-lib.sh
oa_signin a
mark "Google accounts in Online Accounts: $(oa_count)"
kde setsid systemsettings kcm_kaccounts >> "$CASE/systemsettings.log" 2>&1 & SS=$!
atspi wait systemsettings button "Add Account…" 90 && atspi press systemsettings button "Add Account…"
atspi wait systemsettings "list item" Google 60 && mark "provider list shows"
place systemsettings; echo "placed: client area at $PLACED" >> "$CASE/extents.txt"
for t in 0 1 2 3 4 5 6 7 8 9 10 11; do
	{ echo "== t$t $(date +%s.%N)"; python3 /lane/atspi.py extents systemsettings "list item" Google; python3 /lane/atspi.py extents systemsettings "list item" Nextcloud; } >> "$CASE/extents.txt" 2>&1
	case $t in 0|4|11) shot "list-t$t" ;; esac
	sleep 0.5
done
python3 "$SKILL/kwin_script.py" /dev/null "for (const w of workspace.windowList()) if (w.resourceClass == 'systemsettings') print('RIGWIN ' + w.caption + ' ' + JSON.stringify(w.frameGeometry) + ' ' + JSON.stringify(w.clientGeometry) + ' noBorder ' + w.noBorder);" >> "$CASE/kwin-script.log" 2>&1
sleep 1; grep -a 'RIGWIN' "$CASE/session.log" >> "$CASE/extents.txt"
at=$(python3 /lane/atspi.py where systemsettings "list item" Google)
consents=$(google /consents | python3 -I -c 'import json,sys; print(len(json.load(sys.stdin)))')
mark "click at $at (client area at $PLACED) after moving the pointer from 40,40"
"$FAKEINPUT" m:40,40 s:300 "m:$at" s:300 b:272 s:500 >> "$CASE/fakeinput.log" 2>&1
sleep 1; shot after-click
for i in $(seq 15); do [ "$(google /consents | python3 -I -c 'import json,sys; print(len(json.load(sys.stdin)))')" -gt "$consents" ] && break; sleep 1; done
mark "consents before $consents, after $(google /consents | python3 -I -c 'import json,sys; print(len(json.load(sys.stdin)))'); headings: $(python3 /lane/atspi.py tree systemsettings | grep -o "heading | '[^']*Login[^']*'" | tr '\n' ' ')"
for i in $(seq 60); do [ "$(oa_count)" -gt 1 ] && break; sleep 1; done
mark "Google accounts in Online Accounts: $(oa_count)"
kill "$SS" $(pidof systemsettings) 2>/dev/null
