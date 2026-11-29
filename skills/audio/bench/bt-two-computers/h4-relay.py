#!/usr/bin/python3
# h4-relay.py LISTEN_DIR BTVIRT_SOCKET NAME...: one unix socket LISTEN_DIR/NAME.sock per rig computer, which its QEMU serial
# port connects to; each connection is joined to a new btvirt server device (a new connection to BTVIRT_SOCKET).
# Toward btvirt the relay sends every H:4 packet whole, in one write. BlueZ 5.88's emulator/server.c client_read_callback()
# keeps a partial header by adding to pkt_offset while the bytes stay at the read position, so a read that ends inside the
# next packet's header makes it parse old bytes from the start of its buffer: an emulated UART, which delivers a few bytes at
# a time, loses ACL packets and controller commands that way. Toward the guest the bytes pass as they come (the kernel's
# H:4 receiver reassembles). Stops on SIGTERM. Written for the row 990 rig (skill audio, bench/bt-two-computers).
import os
import socket
import struct
import sys
import threading

LISTEN, BTVIRT, NAMES = sys.argv[1], sys.argv[2], sys.argv[3:]
HEADERS = {0x01: (3, lambda h: h[2]), 0x02: (4, lambda h: struct.unpack_from("<H", h, 2)[0]),
           0x03: (3, lambda h: h[2]), 0x05: (4, lambda h: struct.unpack_from("<H", h, 2)[0] & 0x3FFF)}


def log(*args):
    print(*args, flush=True)


def to_btvirt(guest, btvirt, name):
    buf = b""
    try:
        while True:
            data = guest.recv(65536)
            if not data:
                break
            buf += data
            while buf:
                kind = buf[0]
                if kind not in HEADERS:
                    log(f"{name}: unknown H:4 packet type {kind:#04x}, dropping one byte")
                    buf = buf[1:]
                    continue
                hlen, plen = HEADERS[kind]
                if len(buf) < 1 + hlen:
                    break
                total = 1 + hlen + plen(buf[1:1 + hlen])
                if len(buf) < total:
                    break
                btvirt.sendall(buf[:total])
                buf = buf[total:]
    finally:
        for s in (guest, btvirt):
            try:
                s.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass


def to_guest(btvirt, guest):
    try:
        while True:
            data = btvirt.recv(65536)
            if not data:
                break
            guest.sendall(data)
    except OSError:
        pass


def serve(name):
    path = os.path.join(LISTEN, name + ".sock")
    if os.path.exists(path):
        os.unlink(path)
    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(path)
    srv.listen(1)
    while True:
        guest, _ = srv.accept()
        btvirt = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        btvirt.connect(BTVIRT)
        log(f"{name}: guest connected, joined to a new btvirt device")
        threading.Thread(target=to_guest, args=(btvirt, guest), daemon=True).start()
        threading.Thread(target=to_btvirt, args=(guest, btvirt, name), daemon=True).start()


for n in NAMES:
    threading.Thread(target=serve, args=(n,), daemon=True).start()
log("relay ready:", ", ".join(NAMES))
threading.Event().wait()
