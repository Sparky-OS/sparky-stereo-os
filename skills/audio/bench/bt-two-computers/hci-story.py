#!/usr/bin/python3
# hci-story.py FILE: from `btmon -r` text (collect.sh's hci.txt), the events that tell a pairing's story, one line each with
# btmon's time in seconds: connections and disconnections (with reason), authentication, IO capabilities, user confirmation,
# link keys, encryption, L2CAP connection requests with their PSM, RFCOMM SABM per DLCI, and bluetoothd's agent calls.
import re
import sys

KEEP = re.compile(
    r"(Connect Request|Connect Complete|Disconnect|Authentication|IO Capability|User Confirmation|User Passkey|"
    r"Link Key (Request|Notification|Reply|Request Reply|Request Negative)|Simple Pairing Complete|Encryption Change|"
    r"Pin Code|L2CAP: Connection Request|L2CAP: Connection Response|Set Async Balance|Unnumbered Ack|"
    r"MGMT Event: (Device Connected|Device Disconnected|User Confirmation|New Link Key|Authentication Failed|Device Unpaired)|"
    r"org\.bluez\.Agent1|RequestConfirmation|AuthorizeService|RequestAuthorization)")
DETAIL = re.compile(r"^\s+(Reason|Status|PSM|IO capability|Authentication|Passkey|Address|Key type|Encryption|Result): ")

lines = open(sys.argv[1], encoding="utf-8", errors="replace").read().splitlines()
current = None
for line in lines:
    if line[:1] in "<>@=":
        current = None
        if KEEP.search(line):
            m = re.search(r"(\d+\.\d+)\s*$", line)
            t = m.group(1) if m else ""
            head = re.sub(r"\s+(plen|dlen|\{0x|#)\S*.*$", "", line).strip()
            print(f"{t:>12}  {head}")
            current = True
    elif current and DETAIL.match(line):
        print(f"{'':>12}    {line.strip()}")
