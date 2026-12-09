#!/usr/bin/env bash
# Can a user lower the retry counts of the built-in "openai" provider (the one ChatGPT sign-in uses)?
set -u
V=${CODEX_VERSION:-0.175.0}
W=${W:-$RUNNER_TEMP/work}; mkdir -p "$W"; cd "$W"
npm i -g "@openai/codex@$V" >/dev/null 2>&1
echo "codex: $(codex --version 2>&1)"
export CODEX_HOME="$W/home-G"; mkdir -p "$CODEX_HOME"
printf '[model_providers.openai]\nstream_max_retries = 0\nrequest_max_retries = 0\n' > "$CODEX_HOME/config.toml"
echo "=== case G config:"; sed 's/^/    /' "$CODEX_HOME/config.toml"
timeout 60 codex exec --skip-git-repo-check "Reply with the word ok." > "$W/out-G.txt" 2>&1; echo "exit code: $?"
sed 's/^/    /' "$W/out-G.txt" | head -20
export CODEX_HOME="$W/home-H"; mkdir -p "$CODEX_HOME"
printf 'stream_max_retries = 0\nrequest_max_retries = 0\n' > "$CODEX_HOME/config.toml"
echo "=== case H config (top level):"; sed 's/^/    /' "$CODEX_HOME/config.toml"
timeout 60 codex exec --skip-git-repo-check "Reply with the word ok." > "$W/out-H.txt" 2>&1; echo "exit code: $?"
sed 's/^/    /' "$W/out-H.txt" | head -20
