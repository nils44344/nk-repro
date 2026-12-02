#!/usr/bin/env bash
# Round 3: what clears it. A broken dependency fixed by a new version; exclude; Vite 7 missing-sub on the same server.
set +e
V=${1:-8}; W="$PWD/vwork3"; rm -rf "$W"; mkdir -p "$W"; cd "$W"
say(){ echo; echo "=================== $*"; }
echo '{"name":"app","version":"1.0.0","private":true,"type":"module"}' > package.json
npm install -D vite@$V > /dev/null 2>&1
mk(){ d="$W/src-$1-$2"; mkdir -p "$d"; echo "{\"name\":\"$1\",\"version\":\"$2\",\"type\":\"module\",\"main\":\"index.js\"}" > "$d/package.json"; printf '%s\n' "$3" > "$d/index.js"; (cd "$d" && npm pack --silent > /dev/null); echo "$d/$1-$2.tgz"; }
B1=$(mk broken-dep 1.0.0 'export const a = ;'); B2=$(mk broken-dep 1.0.1 'export const a = 1;')
M1=$(mk missing-sub 1.0.0 "import x from 'not-installed-pkg'; export default x;"); N1=$(mk not-installed-pkg 1.0.0 'export default 1;')
echo "node $(node -v), vite $(npx vite --version)"
echo '<!doctype html><script type="module" src="/src/main.js"></script>' > index.html; mkdir -p src
start(){ rm -f vite.log; (npx vite --port 5173 --strictPort $1 > vite.log 2>&1 &); for i in $(seq 1 20); do curl -sf -o /dev/null http://localhost:5173/ && break; sleep 1; done; sleep 1; }
stop(){ pkill -f "vite --port 5173"; sleep 1; }
hit(){ curl -s http://localhost:5173/src/main.js > main.out; sleep 2; curl -s http://localhost:5173/src/main.js > main.out
  grep -o '/node_modules/[^"'"'"']*' main.out | sort -u | while read u; do echo "GET $u -> $(curl -s -o /dev/null -w '%{http_code}' "http://localhost:5173$u")"; done; sleep 3
  echo "--- log lines:"; sed 's/\x1b\[[0-9;]*m//g' vite.log | tr -d '\000' | grep -i "error while updating\|Error during\|PARSE_ERROR\|Could not resolve\|Failed to resolve\|Failed to parse\|optimized\|reloading\|Re-optimizing" | cut -c1-200; : > vite.log; }
say "broken-dep 1.0.0 imported, server running"
npm install "$B1" > /dev/null 2>&1; rm -rf node_modules/.vite; echo "console.log(1)" > src/main.js; start; echo "import { a } from 'broken-dep'; console.log(a)" > src/main.js; hit
say "install fixed broken-dep 1.0.1 while the same server runs"; npm install "$B2" > /dev/null 2>&1; hit; stop
say "plain restart after the fix"; start; hit; stop
say "back to broken 1.0.0, optimizeDeps.exclude ['broken-dep']"; npm install "$B1" > /dev/null 2>&1
echo "export default { optimizeDeps: { exclude: ['broken-dep'] } }" > vite.config.js; rm -rf node_modules/.vite; start; hit; stop; rm vite.config.js
say "missing-sub imported, server running"; npm install "$M1" > /dev/null 2>&1; rm -rf node_modules/.vite; echo "console.log(1)" > src/main.js; start
echo "import d from 'missing-sub'; console.log(d)" > src/main.js; hit
say "install not-installed-pkg while the same server runs"; npm install "$N1" > /dev/null 2>&1; hit; stop
say "plain restart"; start; hit; stop
