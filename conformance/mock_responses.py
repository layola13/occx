#!/usr/bin/env python3
"""Local mock Responses backend for occx conformance (golden class c:
provider local mock SSE replay, CONTRACT.md section 7).

Serves the frozen SSE golden for POST */responses, records the
request body + authorization presence to a capture file, and
prints the bound port on stdout.  Not an upstream capture: the
SSE shapes are transcribed from codex-api sse/responses.rs event
names; real-backend inference is verified separately and labelled.
"""
import http.server
import json
import sys

sse_paths, capture_path = sys.argv[1].split(","), sys.argv[2]
SSES = [open(p, "rb").read() for p in sse_paths]
count = [0]


class Handler(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length) if length else b""
        with open(capture_path, "ab") as f:
            f.write(json.dumps({
                "path": self.path,
                "authorization": bool(self.headers.get("Authorization")),
                "content_type": self.headers.get("Content-Type"),
                "body": json.loads(body or b"{}"),
            }).encode() + b"\n")
        sse = SSES[min(count[0], len(SSES) - 1)]
        count[0] += 1
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Content-Length", str(len(sse)))
        self.end_headers()
        # drip in small chunks so the client really streams
        for i in range(0, len(sse), 97):
            self.wfile.write(sse[i:i + 97])
            self.wfile.flush()

    def log_message(self, *args):
        pass


server = http.server.HTTPServer(("127.0.0.1", 0), Handler)
print(server.server_address[1], flush=True)
server.serve_forever()
