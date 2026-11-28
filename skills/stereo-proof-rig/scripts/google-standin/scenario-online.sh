# scenario-online.sh, sourced by session.sh: one Google sign-in in Online Accounts, then DriveSync and KIO GDrive on it.
# PHASES (in order): oa ds kio refresh refused removed. Env: TOKEN_TTL (seconds an access token lives at the stand-in).
. /lane/oa-lib.sh
PHASES=${PHASES:-oa ds kio refresh refused removed}
has() { case " $PHASES " in *" $1 "*) return 0 ;; esac; return 1; }
secrets() { python3 /lane/secret-items.py com.rtosta.DriveSync > "$CASE/secrets-$1.txt" 2>&1; mark "DriveSync's own credentials in the Secret Service ($1): $(sed -n 's/^unlocked items: \([0-9]*\) locked items: \([0-9]*\)/\1 unlocked, \2 locked/p' "$CASE/secrets-$1.txt")"; }
requests_since() { google /log | python3 -I -c "import json,sys; t=float(sys.argv[1]); print(sum(1 for r in json.load(sys.stdin) if r['t']>=t and r['path'].startswith(sys.argv[2])))" "$1" "$2"; }
count_since() { google "$1" | python3 -I -c "import json,sys; t=float(sys.argv[1]); print(sum(1 for r in json.load(sys.stdin) if r['t']>=t and all(str(r.get(k))==v for k,v in (a.split('=',1) for a in sys.argv[2:]))))" "$2" "${@:3}"; }
notified() { grep -c -F "$1" "$CASE/notifications.txt" 2>/dev/null; }
wait_notified() { local i; for i in $(seq "$2"); do [ "$(notified "$1")" -gt 0 ] && { mark "notified: $1"; return 0; }; sleep 1; done; mark "NOT notified within $2 s: $1"; return 1; }
accounts_json() { cat "$HOME/.local/share/drivesync/accounts/accounts.json" 2>/dev/null; }
ds_accounts() { python3 -I /lane/ds-accounts.py "$HOME/.local/share/drivesync/accounts/accounts.json"; }
setup_until_connection() {
	start_app
	atspi wait drivesync "check box" "Google Drive" 40 || tree drivesync ds-start
	"$FAKEINPUT" s:500 k:57 s:700 >> "$CASE/fakeinput.log" 2>&1
	atspi press drivesync button Continue
	sleep 3
}
post /ttl "{\"seconds\": ${TOKEN_TTL:-3600}}" > /dev/null
REMOTE=$(post /mkdir '{"name": "Rig Sync"}' | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["id"])')
post /put "{\"name\": \"from-drive.txt\", \"parent\": \"$REMOTE\", \"content\": \"written on Drive\\n\"}" > /dev/null
LOCAL=$HOME/drive-rig
mkdir -p "$LOCAL"; printf 'written on this computer\n' > "$LOCAL/from-computer.txt"
mark "remote folder $REMOTE, local folder $LOCAL, access token lifetime ${TOKEN_TTL:-3600} s"

if has oa; then
	oa_signin a
	oa_read after-oa
	google /consents | python3 -I -c 'import json,sys; c=json.load(sys.stdin); print("consents:", len(c)); [print(" ", x["path"], "client", x["client_sha256_12"], "user", x["user"], len(x["scopes"]), "scopes, drive" if "https://www.googleapis.com/auth/drive" in x["scopes"] else "scopes, no drive") for x in c]' > "$CASE/consents-summary.txt"
	mark "$(tr '\n' ' ' < "$CASE/consents-summary.txt")"
	OA_NAME=$(sqlite3 "$HOME/.config/libaccounts-glib/accounts.db" "select name from Accounts where provider='google' order by id limit 1;")
	mark "Online Accounts account name: $OA_NAME"
fi
if has ds; then
	step "DriveSync, no sign-in of its own"
	T0=$(date +%s.%N)
	setup_until_connection
	if atspi wait drivesync label "~Account connected" 40; then mark "DriveSync: account connected"; else mark "DriveSync: NO account connected"; fi
	tree drivesync ds-connection
	shot ds-connection
	mark "browser opened by DriveSync: $(wc -l < "$CASE/browser.log" 2>/dev/null || echo 0) times; consents since start: $(count_since /consents "$T0")"
	mark "DriveSync accounts: $(ds_accounts)"
	secrets after-connect
	stop_app
	ACCOUNT=$(accounts_json | python3 -I -c 'import json,sys; d=json.load(sys.stdin); print(next(iter(d["records"])))' 2>/dev/null || true)
	if [ -n "$ACCOUNT" ]; then
		NAME=$(printf '%s' "$ACCOUNT" | od -An -tx1 | tr -d ' \n')
		mkdir -p "$HOME/.config/drivesync/connections"; chmod 700 "$HOME/.config/drivesync" "$HOME/.config/drivesync/connections"
		printf '[Configuration]\nversion=1\naccount-id=%s\nlocal-uri=file://%s\nremote-id=%s\nremote-path=My Drive / Rig Sync\n' "$ACCOUNT" "$LOCAL" "$REMOTE" > "$HOME/.config/drivesync/connections/$NAME.ini"
		step "DriveSync syncs"
		T1=$(date +%s.%N)
		start_app --background
		for i in $(seq 150); do [ -f "$LOCAL/from-drive.txt" ] && [ "$(requests_since "$T1" /upload/drive)" -gt 0 ] && break; sleep 1; done
		mark "after first sync: local from-drive.txt=$(cat "$LOCAL/from-drive.txt" 2>/dev/null | tr -d '\n'), upload requests=$(requests_since "$T1" /upload/drive), Drive requests refused for scope=$(google /log | python3 -I -c 'import json,sys; print(sum(1 for r in json.load(sys.stdin) if r["status"]==403))')"
		wait_notified 'Google Drive is up to date' 90
		secrets after-sync
	fi
fi
if has kio; then
	step "KIO GDrive on the same account"
	OA_NAME=${OA_NAME:-$(sqlite3 "$HOME/.config/libaccounts-glib/accounts.db" "select name from Accounts where provider='google' order by id limit 1;")}
	{ echo "== kioclient ls gdrive:/"; kde kioclient ls gdrive:/; echo "exit $?"
	  echo "== kioclient ls gdrive:/$OA_NAME/"; kde kioclient ls "gdrive:/$OA_NAME/"; echo "exit $?"
	  echo "== kioclient cat gdrive:/$OA_NAME/Rig Sync/from-drive.txt"; kde kioclient cat "gdrive:/$OA_NAME/Rig Sync/from-drive.txt"; echo "exit $?"; } > "$CASE/kio-gdrive.txt" 2>&1
	# the file's bytes, not only the exit status: a file read with no download address ends with status 0 and nothing
	mark "kio-gdrive: cat gave the file's content: $(kde kioclient cat "gdrive:/$OA_NAME/Rig Sync/from-drive.txt" 2>/dev/null | grep -qx 'written on Drive' && echo yes || echo NO)"
	mark "kio-gdrive: ls account $(grep -A1 '^== kioclient ls gdrive:/[^/]*/$' "$CASE/kio-gdrive.txt" >/dev/null; sed -n '/^== kioclient ls gdrive:\/.*\/$/,/^exit/p' "$CASE/kio-gdrive.txt" | grep -v 'qt.qpa' | tr '\n' ' '); cat: $(sed -n '/^== kioclient cat/,/^exit/p' "$CASE/kio-gdrive.txt" | grep -v 'qt.qpa\|^==' | tr '\n' ' ')"
	kde setsid dolphin "gdrive:/$OA_NAME/Rig Sync/" >> "$CASE/dolphin.log" 2>&1 & D=$!
	sleep 12; shot dolphin-gdrive; kill -TERM "$D" $(pidof dolphin) 2>/dev/null
fi
if has refresh; then
	step "token refresh through SignOn"
	sleep $(( ${TOKEN_TTL:-3600} + 5 ))
	T2=$(date +%s.%N)
	printf 'made after the token expired\n' > "$LOCAL/after-expiry.txt"
	for i in $(seq 120); do [ "$(requests_since "$T2" /upload/drive)" -gt 0 ] && break; sleep 1; done
	mark "after expiry: refresh grants in the case $(count_since /issued 0 grant=refresh_token) (clients: $(google /issued | python3 -I -c 'import json,sys; print(sorted({x.get("client_sha256_12") for x in json.load(sys.stdin) if x.get("grant")=="refresh_token"}))')), uploads since the mark $(requests_since "$T2" /upload/drive), DriveSync accounts: $(ds_accounts)"
	google /issued > "$CASE/issued-after-refresh.json"
	kde kioclient cat "gdrive:/$OA_NAME/Rig Sync/after-expiry.txt" > "$CASE/kio-after-refresh.txt" 2>&1; echo "exit $?" >> "$CASE/kio-after-refresh.txt"
	mark "kio-gdrive after expiry: content read $(grep -qx 'made after the token expired' "$CASE/kio-after-refresh.txt" && echo yes || echo NO), $(tail -1 "$CASE/kio-after-refresh.txt")"
	secrets after-refresh
fi
if has refused; then
	step "Google refuses the stored grant"
	post /refuse '{"user": "a"}' > /dev/null
	T3=$(date +%s.%N)
	printf 'made after the grant was refused\n' > "$LOCAL/after-refusal.txt"
	for i in $(seq 90); do grep -q ReauthorizationRequired "$HOME/.local/share/drivesync/accounts/accounts.json" 2>/dev/null && break; sleep 1; done
	wait_notified 'Google account needs signing in again' 30
	mark "after refusal: DriveSync accounts: $(ds_accounts); refused refresh attempts $(count_since /issued "$T3" refused=True); signon-ui processes: $(pgrep -c signon-ui), started since the refusal: $(ps -o etimes= -C signon-ui 2>/dev/null | awk -v t="$(( $(date +%s) - ${T3%.*} ))" '$1 < t' | wc -l)"
	tree drivesync after-refusal
	shot after-refusal
fi
if has removed; then
	step "the account removed in Online Accounts"
	pgrep -x drivesync > /dev/null || start_app --background
	sleep 5
	kde setsid systemsettings kcm_kaccounts >> "$CASE/systemsettings.log" 2>&1 & SS=$!
	atspi wait systemsettings button "~Remove" 30 || tree systemsettings remove-start
	atspi press systemsettings button "~Remove" || click systemsettings button "~Remove" || tree systemsettings remove-button
	sleep 2
	tree systemsettings remove-dialog
	# the confirmation "Remove Account?" answers with OK
	atspi press systemsettings button OK || click systemsettings button OK
	for i in $(seq 30); do [ "$(oa_count)" = 0 ] && break; sleep 1; done
	mark "Online Accounts Google accounts after removal: $(oa_count)"
	wait_notified 'Google account no longer available' 30
	mark "DriveSync accounts after removal: $(ds_accounts); local files kept: $(ls "$LOCAL" | tr '\n' ' ')"
	secrets after-removal
	shot after-removal
	kill "$SS" $(pidof systemsettings) 2>/dev/null
fi
