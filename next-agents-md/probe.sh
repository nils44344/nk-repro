#!/usr/bin/env bash
# usage: probe.sh <next-version> <scenario>   scenarios: default | ci | optout | existing
set -u
V="$1"; S="$2"
D="$RUNNER_TEMP/app-$V-$S"; rm -rf "$D"; mkdir -p "$D/app"; cd "$D"
cat > package.json <<J
{"name":"probe","version":"1.0.0","private":true,"dependencies":{"next":"$V","react":"19.2.1","react-dom":"19.2.1"}}
J
cat > app/layout.js <<'J'
export default function RootLayout({ children }) { return (<html lang="en"><body>{children}</body></html>); }
J
cat > app/page.js <<'J'
export default function Page() { return <h1>hello</h1>; }
J
if [ "$S" = "optout" ]; then
  printf 'module.exports = { experimental: { agentUpgrade: false } };\n' > next.config.js
fi
if [ "$S" = "norules" ]; then
  printf 'module.exports = { agentRules: false };\n' > next.config.js
fi
if [ "$S" = "bothoff" ]; then
  printf 'module.exports = { agentRules: false, experimental: { agentUpgrade: false } };\n' > next.config.js
fi
if [ "$S" = "existing" ]; then
  printf '# My notes for agents\n\nUse tabs.\n' > AGENTS.md
fi
npm install --no-audit --no-fund --loglevel=error >/dev/null 2>&1 || { echo "RESULT $V $S install-failed"; exit 0; }
git init -q . && git config user.email a@b.c && git config user.name probe
printf 'node_modules\n.next\nnpm-debug.log*\n' > .gitignore
git add -A && git commit -qm base
echo "next installed: $(node -p "require('next/package.json').version")"
if [ "$S" != "ci" ]; then unset CI GITHUB_ACTIONS; fi
PORT=$((3100 + RANDOM % 800))
node node_modules/next/dist/bin/next dev -p $PORT > dev.log 2>&1 &
PID=$!
for i in $(seq 1 40); do
  if curl -s -o /dev/null http://localhost:$PORT/; then break; fi
  sleep 2
done
curl -s http://localhost:$PORT/ | grep -o "<h1>hello</h1>" | head -1
sleep 5
kill $PID 2>/dev/null; sleep 1
if [ "${RUNNER_OS:-}" = "Windows" ]; then taskkill //F //IM node.exe >/dev/null 2>&1; else pkill -f "next dev" 2>/dev/null; pkill -f next-server 2>/dev/null; fi; sleep 2
echo "--- git status --short"; git status --short
echo "--- AGENTS.md exists: $([ -f AGENTS.md ] && echo yes || echo no)"
if [ -f AGENTS.md ]; then echo "--- AGENTS.md ($(wc -c < AGENTS.md) bytes)"; cat AGENTS.md; fi
echo "--- dev.log"; cat dev.log | head -30
echo "RESULT $V $S agents_md=$([ -f AGENTS.md ] && echo yes || echo no)"
