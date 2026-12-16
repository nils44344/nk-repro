#!/usr/bin/env bash
# npm/cli#9800-style: registry-hosted tarball with bundled deps refused with EALLOWREMOTE on npm 12?
set -u
V="$1"
W="${RUNNER_TEMP:-/tmp}/tw-$V"; rm -rf "$W"; mkdir -p "$W/proj"; cd "$W/proj"
export HOME="$W/home"; mkdir -p "$HOME"; export npm_config_userconfig="$W/u"; : > "$npm_config_userconfig"
npm i -g "npm@$V" --prefix "$W/n" >/dev/null 2>&1; export PATH="$W/n/bin:$PATH"
echo "npm $(npm --version) node $(node --version) allow-remote=$(npm config get allow-remote 2>&1)"
run() { echo "[$1]"; shift; "$@" 2>&1 | tail -6; echo "exit=${PIPESTATUS[0]}"; }
echo '{"name":"t","version":"1.0.0"}' > package.json
run "A: lock tailwindcss@4.3.2 + @tailwindcss/oxide-wasm32-wasi" npm install --package-lock-only --ignore-scripts --no-audit --no-fund tailwindcss@4.3.2 @tailwindcss/vite@4.3.2
run "B: update to 4.3.3" npm install --package-lock-only --ignore-scripts --no-audit --no-fund tailwindcss@4.3.3 @tailwindcss/vite@4.3.3
run "C: fresh dir, direct oxide wasm package" bash -c 'mkdir -p d && cd d && echo "{\"name\":\"d\",\"version\":\"1.0.0\"}" > package.json && npm install --package-lock-only --ignore-scripts --no-audit --no-fund @tailwindcss/oxide-wasm32-wasi@4.3.3'
run "D: B with allow-remote=all" npm install --package-lock-only --ignore-scripts --no-audit --no-fund --allow-remote=all tailwindcss@4.3.3 @tailwindcss/vite@4.3.3
rm -rf node_modules package-lock.json
run "E: lock-only 4.3.3 with allow-remote=root" npm install --package-lock-only --ignore-scripts --no-audit --no-fund --allow-remote=root tailwindcss@4.3.3 @tailwindcss/vite@4.3.3
rm -rf node_modules package-lock.json
run "F: full install (not lock-only), default" npm install --ignore-scripts --no-audit --no-fund tailwindcss@4.3.3 @tailwindcss/vite@4.3.3
rm -rf node_modules package-lock.json
run "G: full install, allow-remote=all" npm install --ignore-scripts --no-audit --no-fund --allow-remote=all tailwindcss@4.3.3 @tailwindcss/vite@4.3.3
run "H0: lock written by npm 11 style (allow-remote=all), then npm ci default" bash -c "npm install --package-lock-only --ignore-scripts --no-audit --no-fund --allow-remote=all tailwindcss@4.3.3 @tailwindcss/vite@4.3.3 >/dev/null 2>&1; rm -rf node_modules; npm ci --ignore-scripts --no-audit --no-fund"
