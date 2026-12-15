#!/usr/bin/env bash
# Release-day smoke test: install the newest version of each tool and run the first thing people run. Prints one RESULT line per tool.
set -u
W="$RUNNER_TEMP/smoke"; rm -rf "$W"; mkdir -p "$W"; cd "$W"
res() { echo "RESULT $1 | $2 | $3"; }
run() { # name, version-command, command...
  local name="$1"; shift
  local out; out=$("$@" 2>&1); local rc=$?
  if [ $rc -eq 0 ]; then res "$name" PASS "$(echo "$out" | tail -1 | cut -c1-120)"; else res "$name" "FAIL rc=$rc" "$(echo "$out" | grep -v '^\s*$' | tail -4 | tr '\n' ' ' | cut -c1-400)"; fi
}
mkdir vite && cd vite
echo '{"name":"v","private":true,"type":"module"}' > package.json
npm i vite@latest --no-audit --no-fund --loglevel=error >/dev/null 2>&1
echo "<!doctype html><html><body><script type=module src=/main.js></script></body></html>" > index.html; echo "console.log('hi')" > main.js
echo "vite $(node -p "require('./node_modules/vite/package.json').version")"
run "vite build" bash -c "npx vite build"
cd ..; mkdir ts && cd ts
echo '{"name":"t","private":true}' > package.json
npm i typescript@latest --no-audit --no-fund --loglevel=error >/dev/null 2>&1
echo "typescript $(node -p "require('./node_modules/typescript/package.json').version")"
printf 'const x: number = 1;\nexport function f(a: string): string { return a + x; }\n' > a.ts
run "tsc strict" bash -c "npx tsc --strict --noEmit a.ts && echo ok"
cd ..; mkdir pw && cd pw
echo '{"name":"p","private":true}' > package.json
npm i playwright@latest --no-audit --no-fund --loglevel=error >/dev/null 2>&1
echo "playwright $(node -p "require('./node_modules/playwright/package.json').version")"
run "playwright install chromium" bash -c "npx playwright install chromium"
printf "const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage();await p.setContent('<h1>hi</h1>');console.log(await p.textContent('h1'));await b.close()})()\n" > t.js
run "playwright launch" bash -c "node t.js"
cd ..; mkdir bunp && cd bunp
echo '{"name":"b","private":true}' > package.json
npm i bun@latest --no-audit --no-fund --loglevel=error >/dev/null 2>&1
echo "bun npm package $(node -p "require('./node_modules/bun/package.json').version")"
echo "console.log('bun ok')" > i.ts
run "bun run" bash -c "npx bun i.ts"
cd ..; mkdir rc && cd rc
echo '{"name":"r","private":true}' > package.json
npm i react@latest react-dom@latest --no-audit --no-fund --loglevel=error >/dev/null 2>&1
echo "react $(node -p "require('./node_modules/react/package.json').version") react-dom $(node -p "require('./node_modules/react-dom/package.json').version")"
printf "const React=require('react');const {renderToString}=require('react-dom/server');console.log(renderToString(React.createElement('h1',null,'hi')))\n" > r.js
run "react renderToString" bash -c "node r.js"
cd ..; mkdir pr && cd pr
echo '{"name":"pr","private":true}' > package.json
npm i prettier@latest --no-audit --no-fund --loglevel=error >/dev/null 2>&1
echo "prettier $(node -p "require('./node_modules/prettier/package.json').version")"
echo "const a = {b:1,   c:2}" > f.js
run "prettier format" bash -c "npx prettier --check f.js; npx prettier --write f.js && cat f.js"
cd ..; mkdir ne && cd ne
echo '{"name":"n","private":true}' > package.json
npm i eslint@latest --no-audit --no-fund --loglevel=error >/dev/null 2>&1
echo "eslint $(node -p "require('./node_modules/eslint/package.json').version")"
printf "export default [{rules:{semi:'error'}}];\n" > eslint.config.js; echo "const a = 1" > a.js
run "eslint flat config" bash -c "npx eslint a.js; test \$? -eq 1 && echo 'reported semi as expected'"
