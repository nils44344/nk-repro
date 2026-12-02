#!/usr/bin/env bash
# Vite "error while updating dependencies": which causes print it, and what clears it.
set +e
V=${1:-8}; W="$PWD/vwork"; rm -rf "$W"; mkdir -p "$W"; cd "$W"
say(){ echo; echo "=================== $*"; }
echo '{"name":"app","version":"1.0.0","private":true,"type":"module"}' > package.json
npm install -D vite@$V > /dev/null 2>&1
mk(){ mkdir -p "$W/src-$1"; echo "{\"name\":\"$1\",\"version\":\"1.0.0\",\"type\":\"module\",\"main\":\"index.js\"}" > "$W/src-$1/package.json"; printf '%s\n' "$2" > "$W/src-$1/index.js"; (cd "$W/src-$1" && npm pack --silent > /dev/null); }
mk broken-dep 'export const a = ;'
mk missing-sub "import x from 'not-installed-pkg'; export default x;"
mk good-dep 'export const a = 42;'
npm install ./src-broken-dep/broken-dep-1.0.0.tgz ./src-missing-sub/missing-sub-1.0.0.tgz > /dev/null 2>&1
echo "node $(node -v), npm $(npm -v), vite $(npx vite --version)"
echo '<!doctype html><script type="module" src="/src/main.js"></script>' > index.html; mkdir -p src
start(){ rm -f vite.log; (npx vite --port 5173 --strictPort > vite.log 2>&1 &); for i in $(seq 1 30); do curl -sf -o /dev/null http://localhost:5173/ && break; sleep 1; done; curl -s -o /dev/null http://localhost:5173/src/main.js; sleep 2; }
stop(){ pkill -f "vite --port 5173"; sleep 1; }
hit(){ # request main.js, then every optimized-dep URL it imports
  curl -s http://localhost:5173/src/main.js > main.out; grep -o '/node_modules/.vite/deps/[^"'"'"']*' main.out | sort -u | while read u; do echo "GET $u -> $(curl -s -o /dev/null -w '%{http_code}' "http://localhost:5173$u")"; done; sleep 4; }
log(){ echo "--- vite log:"; sed 's/\x1b\[[0-9;]*m//g' vite.log | tail -n 30; }

for C in broken-dep missing-sub; do
  say "CASE $C: import added while the dev server runs"
  rm -rf node_modules/.vite; echo "console.log('start')" > src/main.js; start
  echo "import d from '$C'; console.log(d)" | sed "s/import d from 'broken-dep'/import { a as d } from 'broken-dep'/" > src/main.js; cat src/main.js
  hit; log
  say "CASE $C: second request, same server"; : > vite.log; hit; log; stop
  say "CASE $C: restart with the import already there"; start; hit; log; stop
  say "CASE $C: restart with --force"; rm -f vite.log; (npx vite --port 5173 --strictPort --force > vite.log 2>&1 &); sleep 6; hit; log; stop
done

say "CONTROL: healthy package installed while the dev server runs"
rm -rf node_modules/.vite; echo "console.log('start')" > src/main.js; start
npm install ./src-good-dep/good-dep-1.0.0.tgz > /dev/null 2>&1; echo "import { a } from 'good-dep'; console.log(a)" > src/main.js; hit; log; stop

say "FIX for missing-sub: install the missing package while the server runs"
mk not-installed-pkg 'export default 1;'
rm -rf node_modules/.vite; echo "import d from 'missing-sub'; console.log(d)" > src/main.js; start; hit; log
npm install ./src-not-installed-pkg/not-installed-pkg-1.0.0.tgz > /dev/null 2>&1; : > vite.log; hit; log; stop
say "then a plain restart"; start; hit; log; stop
