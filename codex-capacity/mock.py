# Local stand-in for the OpenAI Responses API: answers POST /v1/responses with the overload error
# (or a short success for OK_MODEL), and logs every request with its time and model.
import json, os, sys, time
from http.server import BaseHTTPRequestHandler, HTTPServer

MODE = os.environ.get("MODE", "overload")          # overload | plain503
RA = os.environ.get("RA", "")                      # Retry-After header value, empty = none
OK_MODEL = os.environ.get("OK_MODEL", "")          # this model gets a normal answer
LOG = os.environ["MOCK_LOG"]
T0 = time.time()

def sse_ok():
    evs = [
        {"type": "response.created", "response": {"id": "resp_mock"}},
        {"type": "response.output_item.done", "item": {"type": "message", "role": "assistant", "id": "msg_mock",
            "content": [{"type": "output_text", "text": "ok from the mock server"}]}},
        {"type": "response.completed", "response": {"id": "resp_mock", "usage": {"input_tokens": 1,
            "input_tokens_details": None, "output_tokens": 1, "output_tokens_details": None, "total_tokens": 2}}},
    ]
    return "".join(f"event: {e['type']}\ndata: {json.dumps(e)}\n\n" for e in evs).encode()

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def _log(self, status, model):
        with open(LOG, "a") as f:
            f.write(json.dumps({"t": round(time.time() - T0, 1), "method": self.command, "path": self.path,
                                "model": model, "status": status}) + "\n")
    def do_GET(self):
        self._log(404, None); self.send_response(404); self.end_headers()
    def do_POST(self):
        n = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(n)
        try: model = json.loads(body).get("model")
        except Exception: model = "?"
        if self.path.endswith("/responses") and OK_MODEL and model == OK_MODEL:
            data = sse_ok(); self._log(200, model)
            self.send_response(200); self.send_header("Content-Type", "text/event-stream")
            self.send_header("Content-Length", str(len(data))); self.end_headers(); self.wfile.write(data); return
        if self.path.endswith("/responses"):
            data = b'{"error":{"message":"overloaded"}}' if MODE == "plain503" else \
                   b'{"error":{"code":"server_is_overloaded"}}'
            self._log(503, model)
            self.send_response(503); self.send_header("Content-Type", "application/json")
            if RA: self.send_header("Retry-After", RA)
            self.send_header("Content-Length", str(len(data))); self.end_headers(); self.wfile.write(data); return
        self._log(404, model); self.send_response(404); self.end_headers()

HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
