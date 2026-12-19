#!/usr/bin/env sh
set -eu

URL="${MCP_URL:-https://4kcine.com/mcp}"
PROTO="2025-11-25"

post_mcp() {
  curl -sS --max-time 15 -w '\n%{http_code}' -X POST "$URL" \
    -H 'Content-Type: application/json' \
    -H 'Accept: application/json, text/event-stream' \
    -H "MCP-Protocol-Version: $PROTO" \
    -d "$1"
}

check_ok() {
  code=$(printf '%s\n' "$1" | tail -n 1)
  [ "$code" = "200" ] || { printf '%s: expected HTTP 200, got %s\n' "$2" "$code" >&2; exit 1; }
  printf '%s\n' "$1" | grep -E '"result"[[:space:]]*:' >/dev/null || { printf '%s: missing result\n' "$2" >&2; exit 1; }
  if printf '%s\n' "$1" | grep -E '"error"[[:space:]]*:' >/dev/null; then printf '%s: returned JSON-RPC error\n' "$2" >&2; exit 1; fi
}

init=$(post_mcp "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"protocolVersion\":\"$PROTO\",\"capabilities\":{},\"clientInfo\":{\"name\":\"4kcine-handshake\",\"version\":\"1.0.0\"}}}")
check_ok "$init" "initialize"
printf '%s\n' "$init" | grep -E "\"protocolVersion\"[[:space:]]*:[[:space:]]*\"$PROTO\"" >/dev/null || { printf 'initialize: protocol mismatch\n' >&2; exit 1; }

pong=$(post_mcp '{"jsonrpc":"2.0","id":2,"method":"ping","params":{}}')
check_ok "$pong" "ping"

list=$(post_mcp '{"jsonrpc":"2.0","id":3,"method":"tools/list","params":{}}')
check_ok "$list" "tools/list"
for tool in search_titles get_title compare_versions get_collection; do
  printf '%s\n' "$list" | grep -E "\"name\"[[:space:]]*:[[:space:]]*\"$tool\"" >/dev/null || { printf 'tools/list: missing %s\n' "$tool" >&2; exit 1; }
done
printf 'OK %s (protocol %s, initialize/ping/tools/list verified)\n' "$URL" "$PROTO"
