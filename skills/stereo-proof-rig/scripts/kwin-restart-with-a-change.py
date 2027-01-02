#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2027 Daniel Campos Ramos
# SPDX-License-Identifier: GPL-3.0-or-later
"""usage: kwin-restart-with-a-change.py [OUTPUTS] ; keeps the compositor's listening socket, as kwin_wayland_wrapper does, and starts /tmp/kwin_wayland (a
copy of the program, without its file capability) on it again each time it ends. Its clients find the socket "sub" in XDG_RUNTIME_DIR.
HOLD_PRELOAD: libraries for KWin alone. HOLD_GPU: KWin draws on the card the container was given, which its screenshots need; the clients may stay on software."""
import os,socket,subprocess,sys
r=os.environ["XDG_RUNTIME_DIR"]; s=socket.socket(socket.AF_UNIX); s.bind(r+"/sub"); s.listen(128); os.set_inheritable(s.fileno(),True)
env=dict(os.environ); env.pop("DISPLAY",None); "HOLD_GPU" in env and env.pop("LIBGL_ALWAYS_SOFTWARE",None); env.update({"LD_PRELOAD":env["HOLD_PRELOAD"]} if "HOLD_PRELOAD" in env else {}); n=sys.argv[1] if len(sys.argv)>1 else "1"
while True:
    p=subprocess.Popen(["/tmp/kwin_wayland","--virtual","--output-count",n,"--width","1280","--height","800","--wayland-fd",str(s.fileno()),"--socket","sub"],pass_fds=[s.fileno()],env=env)
    open("/tmp/kwinpid","w").write(str(p.pid)); print("started",p.pid,flush=True); print("ended",p.wait(),flush=True)
