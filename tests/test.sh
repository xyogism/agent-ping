#!/usr/bin/env bash
# Self-contained test: runs a throwaway local HTTP server and checks what agent-ping sends.
set -eu
here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'kill $srv 2>/dev/null || true; rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

# 1. dry run prints the JSON payload
out=$(AGENT_PING_URL=http://127.0.0.1:1 AGENT_PING_TOPIC=demo \
      "$here/bin/agent-ping" --dry-run "builder" high approval "need a yes/no")
echo "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["topic"] == "demo" and d["priority"] == 4, d
assert d["title"] == "builder - approval", d
assert d["tags"] == ["warning", "key"], d' || fail "dry-run payload"

# 2. bad input is rejected
AGENT_PING_URL=http://127.0.0.1:1 AGENT_PING_TOPIC=demo "$here/bin/agent-ping" a loud info x 2>/dev/null && fail "bad urgency accepted"
AGENT_PING_URL=http://127.0.0.1:1 AGENT_PING_TOPIC=demo "$here/bin/agent-ping" a low nope x 2>/dev/null && fail "bad reason accepted"
env -u AGENT_PING_URL AGENT_PING_TOPIC=demo "$here/bin/agent-ping" a low info x 2>/dev/null && fail "missing URL accepted"

# 3. real POST to a local server, token sent as a header and not echoed
cat > "$tmp/srv.py" <<'PY'
import http.server, json, sys
class H(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        n = int(self.headers["Content-Length"])
        rec = {"auth": self.headers.get("Authorization"), "body": json.loads(self.rfile.read(n))}
        open(sys.argv[2], "w").write(json.dumps(rec))
        self.send_response(200); self.end_headers()
    def log_message(self, *a): pass
http.server.HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
PY
port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')
python3 "$tmp/srv.py" "$port" "$tmp/rec.json" & srv=$!
sleep 0.5
res=$(AGENT_PING_URL="http://127.0.0.1:$port" AGENT_PING_TOPIC=demo AGENT_PING_TOKEN=dummy-test-value \
      "$here/bin/agent-ping" builder low done "all finished")
[ "$res" = "ntfy status: 200" ] || fail "unexpected output: $res"
python3 - "$tmp/rec.json" <<'PY' || fail "server record"
import json, sys
r = json.load(open(sys.argv[1]))
assert r["auth"] == "Bearer dummy-test-value", r
assert r["body"]["priority"] == 2 and r["body"]["message"] == "low: all finished", r
PY
echo "all agent-ping tests passed"
