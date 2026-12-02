#!/usr/bin/env bash
# Round 2: a package that ships JSX in .js (a common real trigger), and the config fixes.
set +e
V=${1:-8}; W="$PWD/vwork2"; rm -rf "$W"; mkdir -p "$W"; cd "$W"
say(){ echo; echo "=================== $*"; }
echo '{"name":"app","version":"1.0.0","private":true,"type":"module"}' > package.json
npm install -D vite@$V > /dev/null 2>&1; npm install react@19 react-dom@19 > /dev/null 2>&1
mkdir -p src-jsx-dep; echo '{"name":"jsx-dep","version":"1.0.0","type":"module","main":"index.js"}' > src-jsx-dep/package.json
echo 'export const Hello = () => <div>hi</div>;' > src-jsx-dep/index.js; (cd src-jsx-dep && npm pack --silent > /dev/null)
npm install ./src-jsx-dep/jsx-dep-1.0.0.tgz > /dev/null 2>&1
echo "node $(node -v), vite $(npx vite --version), react $(node -p "require('react/package.json').version")"
echo '<!doctype html><script type="module" src="/src/main.js"></script>' > index.html; mkdir -p src
echo "import { Hello } from 'jsx-dep'; console.log(Hello)" > src/main.js
run(){ # $1 = label, vite.config.js already written (or removed)
  say "$1"; [ -f vite.config.js ] && cat vite.config.js
  rm -rf node_modules/.vite vite.log; (npx vite --port 5173 --strictPort > vite.log 2>&1 &)
  for i in $(seq 1 20); do curl -sf -o /dev/null http://localhost:5173/ && break; sleep 1; done
  curl -s http://localhost:5173/src/main.js > main.out; sleep 2; curl -s http://localhost:5173/src/main.js > main.out
  grep -o '/node_modules/[^"'"'"']*jsx-dep[^"'"'"']*' main.out | sort -u | while read u; do echo "GET $u -> $(curl -s -o body.out -w '%{http_code}' "http://localhost:5173$u")"; head -c 300 body.out; echo; done
  sleep 3; echo "server still answering: $(curl -s -o /dev/null -w '%{http_code}' http://localhost:5173/)"
  echo "--- vite log:"; sed 's/\x1b\[[0-9;]*m//g' vite.log | tr -d '\000' | grep -v '^    at \|^      at ' | tail -n 25
  pkill -f "vite --port 5173"; sleep 1; }
rm -f vite.config.js; run "JSX in a dependency's .js file, no config"
cat > vite.config.js <<'JS'
export default { optimizeDeps: { esbuildOptions: { loader: { '.js': 'jsx' } } } }
JS
run "FIX esbuildOptions.loader"
cat > vite.config.js <<'JS'
export default { optimizeDeps: { rolldownOptions: { moduleTypes: { '.js': 'jsx' } } } }
JS
run "FIX rolldownOptions.moduleTypes"
cat > vite.config.js <<'JS'
export default { optimizeDeps: { exclude: ['jsx-dep'] } }
JS
run "optimizeDeps.exclude"
rm -f vite.config.js
say "no config, start with --force (does the server stay up?)"
rm -f vite.log; (npx vite --port 5173 --strictPort --force > vite.log 2>&1 &); sleep 8
echo "server answering: $(curl -s -o /dev/null -w '%{http_code}' http://localhost:5173/)"; pgrep -f "vite --port 5173" > /dev/null && echo "vite process: running" || echo "vite process: exited"
sed 's/\x1b\[[0-9;]*m//g' vite.log | tr -d '\000' | grep -v '^    at \|^      at ' | tail -n 15; pkill -f "vite --port 5173"
