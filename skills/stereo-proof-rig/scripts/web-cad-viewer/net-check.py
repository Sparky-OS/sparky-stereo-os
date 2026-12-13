#!/usr/bin/env python3
# net-check.py: from a container on the lane's internal network, show that only the proxy's allowed hosts are reachable.
import json, socket, ssl, urllib.request
out = {}
def tunnel(host):
    s = socket.create_connection(("rig-proxy", 3128), timeout=15)
    s.sendall(("CONNECT %s:443 HTTP/1.1\r\nHost: %s:443\r\n\r\n" % (host, host)).encode())
    return s.recv(200).split(b"\r\n")[0].decode()
for h in ["cad.onshape.com", "www.onshape.com", "example.com", "www.google-analytics.com"]:
    try: out["proxy " + h] = tunnel(h)
    except Exception as e: out["proxy " + h] = "error " + repr(e)[:100]
for h in ["example.com", "1.1.1.1"]:
    try:
        socket.create_connection((h, 443), timeout=8); out["direct " + h] = "CONNECTED"
    except Exception as e: out["direct " + h] = "blocked " + repr(e)[:80]
print(json.dumps(out, indent=1))
