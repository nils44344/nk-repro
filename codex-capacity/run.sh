#!/usr/bin/env bash
# Codex CLI "Selected model is at capacity": what the CLI prints and how it retries when the
# Responses API answers 503 server_is_overloaded. Runs against a local mock, no OpenAI account.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
V=${CODEX_VERSION:-0.175.0}
W=${W:-$RUNNER_TEMP/work}; mkdir -p "$W"; cd "$W"
npm i -g "@openai/codex@$V" >/dev/null 2>&1
echo "codex: $(codex --version 2>&1)  node: $(node --version)  os: $(uname -sr)"
PORT=8099
export MOCK_API_KEY=mock-key-not-secret

run_case () {  # name mode retry_after req_retries stream_retries model_flag ok_model
  local name=$1 mode=$2 ra=$3 rr=$4 sr=$5 mflag=$6 ok=$7
  export CODEX_HOME="$W/home-$name"; mkdir -p "$CODEX_HOME"
  {
    echo 'model = "gpt-mock-a"'
    echo 'model_provider = "mock"'
    echo '[model_providers.mock]'
    echo 'name = "mock"'
    echo "base_url = \"http://127.0.0.1:$PORT/v1\""
    echo 'env_key = "MOCK_API_KEY"'
    echo 'wire_api = "responses"'
    [ "$rr" != "-" ] && echo "request_max_retries = $rr"
    [ "$sr" != "-" ] && echo "stream_max_retries = $sr"
  } > "$CODEX_HOME/config.toml"
  export MOCK_LOG="$W/log-$name.jsonl"; : > "$MOCK_LOG"
  MODE=$mode RA=$ra OK_MODEL=$ok python3 "$HERE/mock.py" $PORT & local mp=$!
  sleep 1
  curl -s -o /dev/null -w "mock up: HTTP %{http_code} on GET /v1/ping
" http://127.0.0.1:$PORT/v1/ping
  : > "$MOCK_LOG"
  echo; echo "=== case $name: mode=$mode Retry-After=${ra:-none} request_max_retries=$rr stream_max_retries=$sr flags='$mflag'"
  cat "$CODEX_HOME/config.toml" | sed 's/^/    config: /'
  local s=$(date +%s)
  timeout 300 codex exec --skip-git-repo-check $mflag "Reply with the word ok." > "$W/out-$name.txt" 2>&1
  local rc=$? e=$(date +%s)
  echo "exit code: $rc   wall time: $((e - s)) s"
  echo "--- output (last 25 lines):"; tail -25 "$W/out-$name.txt" | sed 's/^/    /'
  echo "--- requests seen by the mock (t = seconds after mock start):"; sed 's/^/    /' "$MOCK_LOG"
  echo "--- POST /v1/responses count: $(grep -c '"/v1/responses"' "$MOCK_LOG")"
  kill $mp; wait $mp 2>/dev/null
}

run_case A overload ""  - - ""            ""
run_case B overload "5" - - ""            ""
run_case C overload "5" 0 0 ""            ""
run_case D overload "30" 0 2 ""           ""
run_case E plain503 ""  - - ""            ""
run_case F overload "5" 0 0 "-m gpt-mock-b" "gpt-mock-b"

exit 0
