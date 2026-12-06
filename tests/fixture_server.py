import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class Handler(BaseHTTPRequestHandler):
    records = [{"id": 1, "data": "Existing"}]

    def do_GET(self):
        if self.path.startswith("/api/notes"):
            self.respond(200, {
                "success": True,
                "data": {
                    "data": self.records,
                    "current_page": 1,
                    "per_page": 15,
                    "total": len(self.records),
                    "last_page": 1,
                    "next_page_url": None,
                    "prev_page_url": None,
                },
            })
            return
        self.respond(404, {"success": False, "message": "Not found"})

    def do_POST(self):
        raw = self.rfile.read(int(self.headers.get("Content-Length", "0"))) or b"{}"
        if self.path == "/api/broadcasting/auth-manual":
            self.respond(200, {
                "success": True,
                "data": {
                    "auth": "test-key:test-signature",
                    "channel_data": '{"user_id":"1","user_info":{"name":"Test"}}',
                },
            })
            return
        body = json.loads(raw)
        record = {"id": len(self.records) + 1, **body}
        self.records.append(record)
        self.respond(201, {"success": True, "data": record})

    def do_PATCH(self):
        length = int(self.headers.get("Content-Length", "0"))
        body = json.loads(self.rfile.read(length) or b"{}")
        record = self.records[0]
        record.update(body)
        self.respond(200, {"success": True, "data": record})

    def do_DELETE(self):
        self.records = self.records[1:]
        self.respond(200, {"success": True, "data": None})

    def respond(self, status, body):
        encoded = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

    def log_message(self, *_args):
        pass


ThreadingHTTPServer(("127.0.0.1", 18765), Handler).serve_forever()
