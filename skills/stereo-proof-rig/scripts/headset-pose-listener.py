#!/usr/bin/env python3
"""Stand-in for the VR runtime's pose socket, for a test with the real phones (not a product route).

KRdp's HeadsetPoseConsumer connects to $XDG_RUNTIME_DIR/stereodroidvr/pose (AF_UNIX, SOCK_SEQPACKET) and sends
fixed 160-byte "SDVR" records (local ABI 1). This listener accepts them, answers nothing, and writes one summary
line a second to the log named on the command line. It refuses to replace a socket another program holds.
Usage: headset-pose-listener.py LOG SECONDS
"""
import math, os, select, socket, stat, struct, sys, time

log_path, seconds = sys.argv[1], float(sys.argv[2])
runtime = os.environ.get("XDG_RUNTIME_DIR") or "/run/user/%d" % os.getuid()
folder = os.path.join(runtime, "stereodroidvr")
path = os.path.join(folder, "pose")
os.makedirs(folder, mode=0o700, exist_ok=True)
if os.path.exists(path):
    probe = socket.socket(socket.AF_UNIX, socket.SOCK_SEQPACKET)
    try:
        probe.connect(path)
        sys.exit("another program is listening on %s; not replaced" % path)
    except OSError:
        os.unlink(path)
    finally:
        probe.close()
listener = socket.socket(socket.AF_UNIX, socket.SOCK_SEQPACKET)
old = os.umask(0o177)
listener.bind(path)
os.umask(old)
listener.listen(4)
out = open(log_path, "a", buffering=1)


def say(text):
    out.write(time.strftime("%Y-%m-%dT%H:%M:%SZ ", time.gmtime()) + text + "\n")


say("listening on $XDG_RUNTIME_DIR/stereodroidvr/pose for %d s" % seconds)
clients, end, tick = [], time.monotonic() + seconds, time.monotonic() + 1
count = {0: 0, 1: 0, 2: 0, 3: 0}
second = {"poses": 0, "valid": 0, "last": None, "lag": []}
try:
    while time.monotonic() < end:
        ready, _, _ = select.select([listener] + clients, [], [], 0.05)
        for s in ready:
            if s is listener:
                c, _ = listener.accept()
                clients.append(c)
                say("connection %d opened" % len(clients))
                continue
            try:
                b = s.recv(256)
            except OSError:
                b = b""
            if not b:
                clients.remove(s)
                s.close()
                say("connection closed")
                continue
            if len(b) != 160 or b[:4] != b"SDVR" or struct.unpack_from("<H", b, 4)[0] != 1:
                say("ignored a record of %d bytes" % len(b))
                continue
            kind = struct.unpack_from("<H", b, 6)[0]
            count[kind] = count.get(kind, 0) + 1
            if kind == 1:
                capture, source, uncertainty, origin = struct.unpack_from("<4Q", b, 72)
                q = struct.unpack_from("<4d", b, 104)
                epoch, mounting, valid = struct.unpack_from("<3I", b, 136)
                second["poses"] += 1
                second["valid"] += valid & 1
                second["last"] = (q, epoch, mounting, origin, uncertainty)
                second["lag"].append((time.clock_gettime_ns(time.CLOCK_BOOTTIME) - capture) / 1e6)
            else:
                reason = struct.unpack_from("<H", b, 148)[0]
                say("record kind %d (0 register, 2 invalidate, 3 end), reason %d" % (kind, reason))
        if time.monotonic() >= tick:
            tick += 1
            if second["poses"]:
                q, epoch, mounting, origin, uncertainty = second["last"]
                x, y, z, w = q
                norm = math.sqrt(x * x + y * y + z * z + w * w)
                yaw = math.degrees(math.atan2(2 * (w * z + x * y), 1 - 2 * (y * y + z * z)))
                pitch = math.degrees(math.asin(max(-1, min(1, 2 * (w * y - z * x)))))
                roll = math.degrees(math.atan2(2 * (w * x + y * z), 1 - 2 * (x * x + y * y)))
                lag = sorted(second["lag"])
                say("poses %d valid %d | q %.4f %.4f %.4f %.4f norm %.6f | z-yaw %.1f y-pitch %.1f x-roll %.1f | epoch %d mount %d origin %d | "
                    "uncertainty %.2f ms | arrival after PC capture %.2f..%.2f ms"
                    % (second["poses"], second["valid"], x, y, z, w, norm, yaw, pitch, roll, epoch, mounting, origin,
                       uncertainty / 1e6, lag[0], lag[-1]))
            second = {"poses": 0, "valid": 0, "last": None, "lag": []}
finally:
    say("ended: registers %d, poses %d, invalidations %d, ends %d" % (count.get(0, 0), count.get(1, 0), count.get(2, 0), count.get(3, 0)))
    for c in clients:
        c.close()
    listener.close()
    try:
        if stat.S_ISSOCK(os.stat(path).st_mode):
            os.unlink(path)
    except OSError:
        pass
