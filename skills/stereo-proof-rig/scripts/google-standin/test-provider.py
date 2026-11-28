#!/usr/bin/python3
"""test-provider.py OUT_DIR EVIDENCE: the rig's test entry of Online Accounts' Google provider.

Copies the installed entry (/usr/share/accounts/providers/kde/google.provider: Debian's or the edition's successor) to
OUT_DIR/google.provider ($XDG_DATA_HOME/accounts/providers, which libaccounts-glib reads before the system folders) with
only ClientId and ClientSecret replaced by the rig's test client, then writes to EVIDENCE the lines that differ, the
installed client shown only as a digest. Endpoints, scopes and options stay exactly as installed.
"""
import difflib
import hashlib
import os
import re
import sys

SOURCE = '/usr/share/accounts/providers/kde/google.provider'
CLIENT = 'rig-online-accounts-299.apps.googleusercontent.com'
# the test client's other half is read from clients.txt beside this script (the stand-in reads the same file)
SECRET = next(line.split()[1] for line in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'clients.txt'), encoding='utf-8')
              if line.split()[:1] == [CLIENT])
out_dir, evidence = sys.argv[1], sys.argv[2]
text = open(SOURCE, encoding='utf-8').read()
test = re.sub(r'(<setting name="ClientId">)[^<]*(</setting>)', r'\g<1>' + CLIENT + r'\2', text, count=1)
test = re.sub(r'(<setting name="ClientSecret">)[^<]*(</setting>)', r'\g<1>' + SECRET + r'\2', test, count=1)
assert test.count(CLIENT) == 1 and test.count(SECRET) == 1, 'the entry has one ClientId and one ClientSecret'
os.makedirs(out_dir, exist_ok=True)
open(os.path.join(out_dir, 'google.provider'), 'w', encoding='utf-8').write(test)
def redact(line):
    return re.sub(r'(<setting name="Client(?:Id|Secret)">)([^<]*)(</setting>)',
        lambda m: m.group(1) + ('sha256:' + hashlib.sha256(m.group(2).encode()).hexdigest()[:12] if m.group(2) not in (CLIENT, SECRET) else m.group(2)) + m.group(3), line)
diff = [redact(l) for l in difflib.unified_diff(text.splitlines(), test.splitlines(), SOURCE, 'test google.provider', lineterm='', n=0)]
changed = [l for l in diff if l[:1] in '+-' and not l.startswith(('+++', '---'))]
with open(evidence, 'w', encoding='utf-8') as f:
    f.write('\n'.join(diff) + '\n')
    f.write(f'lines changed: {len(changed)} (ClientId and ClientSecret only)\n')
sys.exit(0 if len(changed) == 4 and all('Client' in l for l in changed) else 1)
