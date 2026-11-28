#!/usr/bin/python3
"""ds-accounts.py ACCOUNTS_JSON: DriveSync's saved accounts in one line (email, state, Online Accounts link), or none."""
import json, sys
try:
    records = json.load(open(sys.argv[1]))['records'].values()
except (OSError, ValueError, KeyError):
    print('none')
    sys.exit()
print('; '.join(f"{r['account'].get('email')} state={r['account']['state']} online_account={r['account'].get('online_account')}" for r in records) or 'none')
