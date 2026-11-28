# scenario-pim.sh, sourced by session.sh: one Google sign-in in Online Accounts, then what KDE PIM does with Google:
# whether Akonadi has a Google resource from it, and where the Akonadi Google resource's own sign-in goes.
. /lane/oa-lib.sh
owner() { gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.GetNameOwner "$1" 2>/dev/null | tr -d "(',)"; }
oa_signin a
sqlite3 "$HOME/.config/libaccounts-glib/accounts.db" "select s.id, s.name, s.type, st.value from Services s left join Settings st on st.service = s.id and st.key = 'enabled' and st.account = 1;" > "$CASE/oa-services.txt" 2>&1
mark "Online Accounts services of the account: $(tr '\n' ' ' < "$CASE/oa-services.txt")"
mkdir -p "$HOME/.config/akonadi"; printf '[%%General]\nDriver=QSQLITE\n' > "$HOME/.config/akonadi/akonadiserverrc"
kde env RIG_BROWSER_LOG=/case/browser.log setsid akonadictl start > "$CASE/akonadi.log" 2>&1
for i in $(seq 90); do [ -n "$(owner org.freedesktop.Akonadi.Control)" ] && [ -n "$(owner org.freedesktop.Akonadi)" ] && break; sleep 1; done
sleep 5
gdbus call --session --dest org.freedesktop.Akonadi.Control --object-path /AgentManager --method org.freedesktop.Akonadi.AgentManager.agentInstances > "$CASE/akonadi-instances.txt" 2>&1
mark "Akonadi agent instances after the Online Accounts sign-in: $(cat "$CASE/akonadi-instances.txt")"
ID=$(gdbus call --session --dest org.freedesktop.Akonadi.Control --object-path /AgentManager --method org.freedesktop.Akonadi.AgentManager.createAgentInstance akonadi_google_resource 2>&1 | sed -n "s/^('\(.*\)',)$/\1/p")
mark "created Google resource instance: $ID"
for i in $(seq 40); do [ -n "$(owner "org.freedesktop.Akonadi.Agent.$ID")" ] && break; sleep 1; done
# Akonadi 6 loads a resource's settings as a plugin in a client: akonadiagentconfigdialog is the stand-alone one
kde env RIG_BROWSER_LOG=/case/browser.log setsid akonadiagentconfigdialog "$ID" >> "$CASE/akonadi-configure.txt" 2>&1 &
atspi wait akonadiagentconfigdialog "push button" "Configure…" 60 || atspi wait akonadiagentconfigdialog button "Configure…" 5 || tree akonadiagentconfigdialog google-settings
shot google-resource-settings
atspi press akonadiagentconfigdialog "push button" "Configure…" || atspi press akonadiagentconfigdialog button "Configure…" || tree akonadiagentconfigdialog google-settings-press
for i in $(seq 40); do [ -s "$CASE/browser.log" ] && break; sleep 1; done
python3 -I - "$CASE/browser.log" > "$CASE/pim-signin.txt" 2>&1 <<'PY'
import hashlib, sys, urllib.parse
for line in open(sys.argv[1]):
    parts = line.split()
    if len(parts) < 2 or not parts[1].startswith('http'):
        continue
    url = urllib.parse.urlsplit(parts[1])
    q = dict(urllib.parse.parse_qsl(url.query))
    print(url.netloc + url.path, 'client sha256', hashlib.sha256(q.get('client_id', '').encode()).hexdigest()[:12],
        'redirect', q.get('redirect_uri'), 'scopes', q.get('scope', '').split())
PY
mark "Akonadi Google resource sign-in opened: $(head -1 "$CASE/pim-signin.txt")"
mark "Online Accounts client sha256: $(python3 -I -c "import hashlib,sqlite3,ast; c=sqlite3.connect('$HOME/.config/libaccounts-glib/accounts.db'); v=c.execute(\"select value from Settings where key='auth/oauth2/web_server/ClientId'\").fetchone()[0]; print(hashlib.sha256(ast.literal_eval(v).encode()).hexdigest()[:12])")"
