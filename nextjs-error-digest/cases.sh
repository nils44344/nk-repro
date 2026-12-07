#!/usr/bin/env bash
# Next.js production "digest" errors: what the visitor, the browser console, the server log and onRequestError each show.
set -u
cd "$(dirname "$0")"
H=$PWD
echo "node $(node -v), npm $(npm -v), $(uname -sr)"
mkdir -p "$H/probe" && cd "$H/probe" && npm init -y >/dev/null && npm i --no-audit --no-fund playwright@1.65.2 >/dev/null 2>&1 \
  && npx playwright install --with-deps chromium >/dev/null 2>&1 && echo "playwright $(npx playwright --version)"
cp "$H/probe.mjs" "$H/probe/probe.mjs"

kill_group() { kill -TERM -- "-$1" 2>/dev/null; sleep 1; kill -KILL -- "-$1" 2>/dev/null; }
wait_up() { for i in $(seq 1 90); do curl -s -o /dev/null "$1" && return 0; sleep 1; done; echo "server did not answer at $1"; return 1; }

for V in 16.5.0 16.4.6; do
  echo; echo "================ next@$V (production: next build + next start) ================"
  W="$H/w-$V"; rm -rf "$W"; cp -r "$H/app" "$W"; cd "$W"
  sed -i "s/NEXT_VERSION/$V/" package.json
  npm i --no-audit --no-fund >/dev/null 2>&1; echo "installed next $(node -p "require('next/package.json').version"), react $(node -p "require('react/package.json').version")"
  npx next telemetry disable >/dev/null 2>&1
  npx next build > build.log 2>&1; echo "build exit $?"; tail -25 build.log
  setsid npx next start -p 3100 > server.log 2>&1 & SP=$!
  wait_up http://localhost:3100/ || true
  for p in /boom /caught /custom /api/boom; do
    code=$(curl -s -o body.txt -w '%{http_code}' "http://localhost:3100$p")
    echo; echo "--- curl $p -> HTTP $code; body grep:"
    grep -o -E '(Application error[^<]{0,200}|Internal Server Error|Digest: ?[A-Za-z0-9-]+|the real cause|digest[^<]{0,80})' body.txt | sort -u | head -8
  done
  node "$H/probe/probe.mjs" http://localhost:3100
  sleep 2
  echo; echo "--- SERVER LOG (next start stdout+stderr), next@$V ---"; cat server.log
  kill_group $SP
  cd "$H"
done

echo; echo "================ next@16.5.0 dev (next dev) ================"
cd "$H/w-16.5.0"
setsid npx next dev -p 3101 > dev.log 2>&1 & DP=$!
wait_up http://localhost:3101/ || true
for p in /boom /caught /api/boom; do
  code=$(curl -s -o dbody.txt -w '%{http_code}' "http://localhost:3101$p")
  echo "--- dev curl $p -> HTTP $code; 'the real cause' in body: $(grep -c 'the real cause' dbody.txt) line(s); generic text: $(grep -c 'omitted in production' dbody.txt)"
done
node "$H/probe/probe.mjs" http://localhost:3101 2>&1 | head -80
sleep 2
echo; echo "--- DEV LOG ---"; tail -60 dev.log
kill_group $DP
echo; echo "done $(date -u)"
