#!/usr/bin/env python3
"""A tiny stand-in for a company's internal 'orders' web service. Returns JSON on port 8080."""
import json, os, socket
from http.server import BaseHTTPRequestHandler, HTTPServer

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            body = {"status": "ok", "host": socket.gethostname(), "user": os.getenv("USER", "?")}
        else:
            body = {"service": "orders-api", "orders": [{"id": 1, "item": "switch"}, {"id": 2, "item": "cable"}]}
        data = json.dumps(body).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(data)
    def log_message(self, fmt, *args):
        print(fmt % args, flush=True)   # goes to the journal

HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
