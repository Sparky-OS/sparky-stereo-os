# scenario-choose.sh, sourced by session.sh: DriveSync's setup with OA_ACCOUNTS (0, 1 or 2) Google accounts in Online Accounts.
# With 2 it chooses the second one in the list; with 0 it presses "Open Online Accounts".
. /lane/oa-lib.sh
accounts_json() { cat "$HOME/.local/share/drivesync/accounts/accounts.json" 2>/dev/null; }
case "${OA_ACCOUNTS:-2}" in
	1) oa_signin a ;;
	2) oa_signin a; oa_signin b ;;
esac
mark "Google accounts in Online Accounts: $(oa_count)"
start_app
atspi wait drivesync "check box" "Google Drive" 40 || tree drivesync choose-start
"$FAKEINPUT" s:500 k:57 s:700 >> "$CASE/fakeinput.log" 2>&1
atspi press drivesync button Continue
sleep 6
tree drivesync choose-page
shot choose-page
mark "connection page: online list rows $(grep -c 'online-account-\|^ *list item' "$CASE/atspi-choose-page.txt"), no-account sentence $(grep -c "No Google account in Online Accounts has DriveSync switched on" "$CASE/atspi-choose-page.txt"), Open Online Accounts $(grep -c "'Open Online Accounts'" "$CASE/atspi-choose-page.txt"), own sign-in $(grep -c "Sign in with Google" "$CASE/atspi-choose-page.txt")"
if [ "${OA_ACCOUNTS:-2}" = 2 ]; then
	ROW=$(sqlite3 "$HOME/.config/libaccounts-glib/accounts.db" "select name from Accounts where provider='google' order by id limit 1 offset 1;")
	mark "choosing the second account: $ROW"
	atspi press drivesync "list item" "$ROW" || click drivesync "list item" "$ROW" || atspi press drivesync "row" "$ROW"
	if atspi wait drivesync label "~Account connected" 40; then mark "DriveSync: account connected"; else mark "DriveSync: NO account connected"; fi
	mark "DriveSync accounts: $(accounts_json | python3 -I -c 'import json,sys; d=json.load(sys.stdin); print([(r["account"].get("email"), r["account"].get("online_account")) for r in d["records"].values()])' 2>/dev/null)"
	shot chosen
fi
if [ "${OA_ACCOUNTS:-2}" = 0 ]; then
	atspi press drivesync button "Open Online Accounts" || mark "no Open Online Accounts button"
	if atspi wait systemsettings "~button" "Add Account…" 30 || atspi wait systemsettings button "Add Account…" 5; then mark "System Settings opened on Online Accounts"; else mark "System Settings NOT opened on Online Accounts"; fi
	shot opened-online-accounts
fi
