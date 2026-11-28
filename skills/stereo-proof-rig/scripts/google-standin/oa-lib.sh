# oa-lib.sh, sourced by the scenarios inside the session: Online Accounts through its own System Settings page, read back.
# what every program of the Plasma login has (the scenario's own shell was started before the login set them)
kde() { env WAYLAND_DISPLAY=wayland-0 QT_QPA_PLATFORM=wayland XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 "$@"; }
post() { curl -s -X POST -H 'Content-Type: application/json' -d "$2" "http://127.0.0.1:8099$1"; }
step() { mark "STEP $*"; }
atspi() { python3 /lane/atspi.py "$@" >> "$CASE/atspi.log" 2>&1; }
tree() { python3 /lane/atspi.py tree "$1" > "$CASE/atspi-$2.txt" 2>&1; }
# KWin places the program's window at the screen's corner without a border, then a second script prints the window's
# client area with a token of this call; a node's window coordinates (AT-SPI) plus that origin are the screen's, where
# KWin's fake input clicks. A window is the program's when its resource class (on Wayland the app id, DriveSync's is
# com.rtosta.DriveSync) contains the name, in any case: a click with no fresh origin is not made.
place() {
	local mark="RIGPLACE-$$-$RANDOM" match="w.resourceClass.toLowerCase().includes('${1,,}')"
	python3 "$SKILL/kwin_script.py" /dev/null "for (const w of workspace.windowList()) if ($match && w.normalWindow) { w.noBorder = true; w.frameGeometry = {x: 0, y: 0, width: 1400, height: 860}; }" >> "$CASE/kwin-script.log" 2>&1
	sleep 1
	python3 "$SKILL/kwin_script.py" /dev/null "for (const w of workspace.windowList()) if ($match && w.normalWindow) print('$mark ' + w.resourceClass + ' ' + Math.round(w.clientGeometry.x) + ' ' + Math.round(w.clientGeometry.y));" >> "$CASE/kwin-script.log" 2>&1
	sleep 1
	PLACED=$(grep -a "$mark" "$CASE/session.log" | tail -1 | awk '{print $(NF-1), $NF}')
	[ -n "$PLACED" ]
}
click() {
	place "$1" || { mark "click $1 $2 '$3': no window of $1 to place"; return 1; }
	local at x y
	at=$(python3 /lane/atspi.py where "$1" "$2" "$3" "${4:-1}" 2>>"$CASE/atspi.log") || return 1
	x=$(( ${at%,*} + ${PLACED% *} )); y=$(( ${at#*,} + ${PLACED#* } + ${5:-0} ))
	mark "click $1 $2 '$3' at $x,$y (window $at, client area at $PLACED)"
	# the pointer comes from elsewhere, so the program sees it move onto the node before the press
	"$FAKEINPUT" m:40,40 s:300 "m:$x,$y" s:300 b:272 s:500 >> "$CASE/fakeinput.log" 2>&1
}
oa_count() { kde ag-tool list-accounts 2>/dev/null | grep -c -i 'google'; }
# Online Accounts: one sign-in as the stand-in's user $1 (a or b), through System Settings > Online Accounts and signon-ui
oa_signin() {
	local before attempt i; before=$(oa_count)
	post /next-user "{\"user\": \"$1\"}" > /dev/null
	step "online accounts sign-in as user $1 ($before Google accounts before)"
	# libaccounts' database exists once the login's kded6 has opened it; wait for it before the page
	for i in $(seq 30); do [ -s "$HOME/.config/libaccounts-glib/accounts.db" ] && break; kde ag-tool list-accounts > /dev/null 2>&1; sleep 1; done
	if [ ! -s "$HOME/.config/libaccounts-glib/accounts.db" ]; then
		# libaccounts reads $ACCOUNTS as its database folder: a case variable of that name (this rig's first form of
		# OA_ACCOUNTS did it) makes every program of the login fail with "Error opening accounts DB: unable to open database
		# file" and Online Accounts show an empty provider list; the case ends here with the login's state written down
		{ echo "== kded6 environment"; tr '\0' '\n' < "/proc/$(pidof kded6 | cut -d' ' -f1)/environ" | grep -E '^(HOME|XDG_|ACCOUNTS|USER)' ;
		  echo "== ~/.config"; ls -la "$HOME/.config"; echo "== ag-tool"; kde ag-tool list-accounts; echo "exit $?";
		  echo "== mounts of the home"; grep " $HOME" /proc/self/mounts; df -h "$HOME"; } > "$CASE/accounts-db-fault.txt" 2>&1
		mark "libaccounts could not open its database in this login ($(grep -c 'Error opening accounts DB' "$CASE/session.log") lines in the login's log): case ended, to run again"
		exit 3
	fi
	sleep 3
	for attempt in 1 2 3; do
		kde setsid systemsettings kcm_kaccounts >> "$CASE/systemsettings.log" 2>&1 & SS=$!
		if atspi wait systemsettings button "Add Account…" 90; then
			atspi press systemsettings button "Add Account…"
			# the provider list's items have neither an AT-SPI action nor keyboard focus: click "Google" with the pointer
			if atspi wait systemsettings "list item" Google 60; then
				sleep 2
				local consents; consents=$(google /consents | python3 -I -c 'import json,sys; print(len(json.load(sys.stdin)))')
				click systemsettings "list item" Google || tree systemsettings "oa-providers-$1-$attempt"
				for i in $(seq 15); do [ "$(google /consents | python3 -I -c 'import json,sys; print(len(json.load(sys.stdin)))')" -gt "$consents" ] && break; sleep 1; done
				if [ "$(google /consents | python3 -I -c 'import json,sys; print(len(json.load(sys.stdin)))')" -le "$consents" ]; then
					mark "online accounts: the click started no consent"; tree systemsettings "oa-after-click-$1-$attempt"; shot "oa-after-click-$1-$attempt"
				fi
			else
				tree systemsettings "oa-no-providers-$1-$attempt"
			fi
		else
			tree systemsettings "oa-start-$1-$attempt"
		fi
		for i in $(seq 90); do [ "$(oa_count)" -gt "$before" ] && break; sleep 1; done
		shot "oa-signin-$1-$attempt"
		kill "$SS" $(pidof systemsettings) 2>/dev/null; wait "$SS" 2>/dev/null; sleep 1
		[ "$(oa_count)" -gt "$before" ] && break
		mark "online accounts: attempt $attempt added no account ($(grep -c 'DB is locked' "$CASE/systemsettings.log") 'DB is locked' lines in System Settings' log)"
		tree signon-ui "signon-ui-$1-$attempt"
	done
	if [ "$(oa_count)" -gt "$before" ]; then mark "online accounts: Google account added ($(oa_count) now, attempt $attempt)"; else mark "online accounts: NO account added"; fi
}
# What Online Accounts and SignOn keep, without a secret value: accounts and their settings (client shown as a digest),
# SignOn's tables, and the names of the wallet entries that hold the tokens
oa_read() {
	{
		echo "== ag-tool list-accounts"; kde ag-tool list-accounts
		echo "== accounts.db"
		sqlite3 "$HOME/.config/libaccounts-glib/accounts.db" "select id,name,provider,enabled from Accounts;" 2>&1
		sqlite3 "$HOME/.config/libaccounts-glib/accounts.db" "select account,service,key,type,case when key like '%Client%' then 'value withheld, '||length(value)||' bytes' else value end from Settings;" 2>&1
		echo "== signon.db tables"; sqlite3 "$HOME/.config/signond/signon.db" ".tables" 2>&1
		sqlite3 "$HOME/.config/signond/signon.db" "select id,caption,username,flags,type from CREDENTIALS;" 2>&1
		sqlite3 "$HOME/.config/signond/signon.db" "select * from ACL;" 2>&1
		echo "== signon secret.db"; ls -la "$HOME/.config/signond/" 2>&1
		echo "== wallet entries (names only)"; python3 /lane/wallet-entries.py 2>&1
	} > "$CASE/oa-$1.txt" 2>&1
	google /consents > "$CASE/consents-$1.json"; google /issued > "$CASE/issued-$1.json"
}
