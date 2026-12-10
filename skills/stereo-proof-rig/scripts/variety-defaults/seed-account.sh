# seed-account.sh (USER_SETUP): an account that has run Stereo Variety before: the installed package's shipped settings
# with SEED_EDITS applied (python statements on a dict of key -> value lines and a list of sources), .firstrun written.
# SEED_SMALL=N: N pictures of 800x600 in ~/Pictures/small (each smaller than the 1920x1080 screen).
# NO_AUTOSTART=1: the account's autostart entry for Variety (from /etc/skel since +stereo3d3) is removed, for a row that
# starts Variety by hand: the entry's own start 20 s after login would find it running and, by Variety's rule for a second
# start with no command, open its Preferences window over the desktop.
set -eu
C=$HOME/.config/variety; mkdir -p "$C"
python3 -I - "$C/variety.conf" <<'PY'
import os, re, sys
src = open("/usr/lib/python3/dist-packages/variety/data/config/variety.conf").read()
out = []
kv = {}
sources = []
for line in src.splitlines():
    m = re.match(r"^(\w+) = (.*)$", line)
    if m and re.match(r"src\d+$", m.group(1)):
        sources.append(m.group(2)); continue
    if m:
        kv[m.group(1)] = m.group(2)
    out.append(line)
home = os.environ["HOME"]
exec(os.environ.get("SEED_EDITS", ""))
text = []
in_sources = False
for line in out:
    m = re.match(r"^(\w+) = ", line)
    if m and m.group(1) in kv:
        line = "%s = %s" % (m.group(1), kv[m.group(1)])
    text.append(line)
    if line.strip() == "[sources]":
        text.extend("src%d = %s" % (i + 1, s) for i, s in enumerate(sources))
open(sys.argv[1], "w").write("\n".join(text) + "\n")
PY
: > "$C/.firstrun"
[ "${NO_AUTOSTART:-0}" = 1 ] && rm -f "$HOME/.config/autostart/variety.desktop"
if [ -n "${SEED_SMALL:-}" ]; then
	mkdir -p "$HOME/Pictures/small"
	python3 -I -c "
import sys
from PIL import Image
for i in range(int(sys.argv[1])):
    Image.new('RGB', (800, 600), ((i * 37) % 256, (i * 91) % 256, (i * 53) % 256)).save('$HOME/Pictures/small/small%02d.png' % i)
" "$SEED_SMALL"
fi
grep -c '^src' "$C/variety.conf"
