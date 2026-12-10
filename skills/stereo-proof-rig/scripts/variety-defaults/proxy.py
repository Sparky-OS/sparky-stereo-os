#!/usr/bin/python3
"""proxy.py LOG PORT: a counting stand-in for the internet. Every request a program sends through it (HTTP_PROXY,
HTTPS_PROXY) is written to LOG as one line (time, method, target) and refused with 502, so nothing leaves the rig and
"nothing fetched" is a count of zero lines."""
import socketserver
import sys
import time

LOG, PORT = sys.argv[1], int(sys.argv[2])


class Handler(socketserver.StreamRequestHandler):
	def handle(self):
		line = self.rfile.readline(8192).decode("latin-1").strip()
		if not line:
			return
		with open(LOG, "a") as f:
			f.write("%.3f %s\n" % (time.time(), line))
		self.wfile.write(b"HTTP/1.1 502 Rig has no internet\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")


socketserver.ThreadingTCPServer.allow_reuse_address = True
with socketserver.ThreadingTCPServer(("127.0.0.1", PORT), Handler) as server:
	server.serve_forever()
