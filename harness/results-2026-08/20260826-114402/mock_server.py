import json, os
from http.server import BaseHTTPRequestHandler, HTTPServer

CODE_REPLY = (
    "Here is the implementation:\n```python\n"
    "def caesar_shift(text, k):\n"
    "    out = []\n"
    "    for ch in text:\n"
    "        if 'a' <= ch <= 'z':\n"
    "            out.append(chr((ord(ch) - 97 + k) % 26 + 97))\n"
    "        elif 'A' <= ch <= 'Z':\n"
    "            out.append(chr((ord(ch) - 65 + k) % 26 + 65))\n"
    "        else:\n"
    "            out.append(ch)\n"
    "    return ''.join(out)\n"
    "```\nDone."
)

def handler(body):
    msgs = body.get("messages", [])
    text = " ".join(m.get("content") or "" for m in msgs)
    if body.get("tools") and "weather" in text.lower():
        msg = {"role": "assistant", "content": None,
               "tool_calls": [{"id": "call_1", "type": "function",
                   "function": {"name": "get_weather",
                       "arguments": json.dumps({"city": "Tokyo", "unit": "celsius"})}}]}
        comp = 20
    elif "caesar_shift" in text:
        msg = {"role": "assistant", "content": CODE_REPLY}
        comp = 120
    elif "XR-1" in text:
        msg = {"role": "assistant",
               "content": 'Based on the snippet: {"answer": "10,772 meters", "source": "snippet"}'}
        comp = 25
    else:
        msg = {"role": "assistant", "content": "unknown task"}
        comp = 5
    n = len(text) // 4
    return {"id": "mock", "object": "chat.completion", "model": body.get("model", "mock"),
            "choices": [{"index": 0, "finish_reason": "stop", "message": msg}],
            "usage": {"prompt_tokens": n, "completion_tokens": comp, "total_tokens": n + comp}}

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def _models(self):
        b = json.dumps({"object": "list", "data": [{"id": "mock-model"}]}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)
    def do_GET(self):
        if self.path.startswith("/v1/models"):
            self._models()
        else:
            self.send_error(404)
    def do_POST(self):
        ln = int(self.headers.get("Content-Length", 0))
        body = json.loads(self.rfile.read(ln) or b"{}")
        b = json.dumps(handler(body)).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)

HTTPServer(("127.0.0.1", int(os.environ.get("MOCK_PORT", "8099"))), H).serve_forever()
