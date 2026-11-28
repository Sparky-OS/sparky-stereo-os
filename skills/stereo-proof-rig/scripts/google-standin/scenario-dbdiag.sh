# scenario-dbdiag.sh: who creates libaccounts' database in a fresh login, and what ag-tool says.
. /lane/oa-lib.sh
for t in 0 10 30; do
	sleep "$t"
	{ echo "== after +$t s"; ls -la "$HOME/.config/libaccounts-glib" 2>&1; env | grep -E '^(ACCOUNTS|XDG_CONFIG_HOME|HOME)='; kde ag-tool list-accounts; echo "exit $?"; ls -la "$HOME/.config/libaccounts-glib" 2>&1; } >> "$CASE/dbdiag.txt" 2>&1
done
ps -eo pid,comm,args | grep -E 'kded|signond|kaccounts' | grep -v grep >> "$CASE/dbdiag.txt"
