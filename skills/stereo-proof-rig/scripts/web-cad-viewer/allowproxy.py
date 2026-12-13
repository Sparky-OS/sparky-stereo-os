#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# allowproxy.py PORT LOG SUFFIX...: an HTTP CONNECT proxy that lets a rig reach only the named hosts (a host equal to a
# suffix or ending in "." + suffix), on port 443 only, and never an address of a private, loopback or link-local network.
# Every request is one JSON line in LOG (time, method, host, port, verdict, bytes each way). Anything else is refused
# with 403 and logged. Row 1207: the Stereo Browser in the rig reaches Onshape's own hosts and nothing else.
import asyncio, ipaddress, json, socket, sys, time

PORT = int(sys.argv[1]); LOG = sys.argv[2]; SUFFIXES = [s.lower().strip(".") for s in sys.argv[3:]]

def log(**kv):
    kv["t"] = round(time.time(), 3)
    with open(LOG, "a") as f:
        f.write(json.dumps(kv) + "\n")

def allowed_host(host):
    h = host.lower().strip(".")
    return any(h == s or h.endswith("." + s) for s in SUFFIXES)

async def pipe(r, w, counter, key):
    try:
        while True:
            b = await r.read(65536)
            if not b:
                break
            counter[key] += len(b)
            w.write(b)
            await w.drain()
    except Exception:
        pass
    finally:
        try:
            w.close()
        except Exception:
            pass

async def handle(reader, writer):
    try:
        head = await asyncio.wait_for(reader.readuntil(b"\r\n\r\n"), 30)
    except Exception:
        writer.close(); return
    line = head.split(b"\r\n", 1)[0].decode("latin1")
    parts = line.split(" ")
    method = parts[0] if parts else ""
    target = parts[1] if len(parts) > 1 else ""
    if method != "CONNECT":
        log(method=method, target=target[:200], verdict="refused-method")
        writer.write(b"HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n"); await writer.drain(); writer.close(); return
    host, _, port = target.rpartition(":")
    host = host.strip("[]")
    try:
        port = int(port)
    except ValueError:
        port = -1
    if port != 443 or not allowed_host(host):
        log(method=method, host=host, port=port, verdict="refused-host")
        writer.write(b"HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n"); await writer.drain(); writer.close(); return
    try:
        infos = await asyncio.get_running_loop().getaddrinfo(host, port, type=socket.SOCK_STREAM)
    except Exception as e:
        log(method=method, host=host, port=port, verdict="dns-failed", error=str(e)[:200])
        writer.write(b"HTTP/1.1 502 Bad Gateway\r\nContent-Length: 0\r\n\r\n"); await writer.drain(); writer.close(); return
    addrs = [i[4][0] for i in infos]
    public = [a for a in addrs if ipaddress.ip_address(a).is_global]
    if not public:
        log(method=method, host=host, port=port, verdict="refused-address", addrs=addrs)
        writer.write(b"HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n"); await writer.drain(); writer.close(); return
    # IPv4 first: the station's IPv6 route loses packets
    public.sort(key=lambda a: ":" in a)
    try:
        ur, uw = await asyncio.wait_for(asyncio.open_connection(public[0], port), 20)
    except Exception as e:
        log(method=method, host=host, port=port, verdict="connect-failed", addr=public[0], error=str(e)[:200])
        writer.write(b"HTTP/1.1 502 Bad Gateway\r\nContent-Length: 0\r\n\r\n"); await writer.drain(); writer.close(); return
    writer.write(b"HTTP/1.1 200 Connection Established\r\n\r\n"); await writer.drain()
    counter = {"up": 0, "down": 0}
    t0 = time.time()
    await asyncio.gather(pipe(reader, uw, counter, "up"), pipe(ur, writer, counter, "down"))
    log(method=method, host=host, port=port, verdict="allowed", addr=public[0], up=counter["up"], down=counter["down"], seconds=round(time.time() - t0, 1))

async def main():
    server = await asyncio.start_server(handle, "0.0.0.0", PORT)
    log(method="START", verdict="listening", suffixes=SUFFIXES, port=PORT)
    async with server:
        await server.serve_forever()

asyncio.run(main())
