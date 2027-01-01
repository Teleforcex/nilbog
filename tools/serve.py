#!/usr/bin/env python3
"""Serves build/web over https. Settings: PORT, CERT, KEY. Only files in that folder, read only."""

import gzip
import json
import os
import ssl
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "build" / "web"
TYPES = {".html": "text/html; charset=utf-8", ".js": "text/javascript", ".wasm": "application/wasm", ".png": "image/png", ".jpg": "image/jpeg", ".otf": "font/otf"}
FOLDERS = ("room", "timeline")  # the trial room and the pictures: the only folders inside
packed: dict[str, tuple[int, bytes]] = {}


def version() -> str:
    for line in (ROOT / "project.godot").read_text().splitlines():
        if line.startswith("config/version="):
            return line.split('"')[1]
    return "?"


class Page(BaseHTTPRequestHandler):
    timeout = 60

    def do_GET(self):
        asked = self.path.split("?")[0]
        name = Path(asked).name
        folder = next((f for f in FOLDERS if asked.startswith(f"/{f}/")), "")
        if not name or asked == f"/{folder}/":
            name = "index.html"
        if folder:
            name = f"{folder}/{name}"
        if name == "status":
            ok = (WEB / "index.pck").exists()
            says = (WEB / "news.txt").read_text().strip() if (WEB / "news.txt").exists() else ""
            return self.reply(200, json.dumps({"ok": ok, "version": version(), "says": says}).encode(), "application/json")
        file = WEB / name
        if not file.is_file():
            return self.reply(404, b"not here", "text/plain")
        at = file.stat().st_mtime_ns
        if self.headers.get("If-None-Match") == f'"{at}"':
            self.send_response(304)
            return self.end_headers()
        if packed.get(name, (0, b""))[0] != at:
            packed[name] = (at, gzip.compress(file.read_bytes(), 6))
        self.reply(200, packed[name][1], TYPES.get(file.suffix, "application/octet-stream"), at)

    def reply(self, code, body, kind, tag=None):
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-cache" if tag else "no-store")
        if tag:
            self.send_header("ETag", f'"{tag}"')
            self.send_header("Content-Encoding", "gzip")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    server = ThreadingHTTPServer(("0.0.0.0", int(os.environ["PORT"])), Page)  # noqa: S104
    tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    tls.load_cert_chain(os.environ["CERT"], os.environ["KEY"])
    server.socket = tls.wrap_socket(server.socket, server_side=True, do_handshake_on_connect=False)
    print("serving", WEB, "on port", os.environ["PORT"])
    server.serve_forever()
