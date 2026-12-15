#!/usr/bin/env bash
# usage: probe.sh <typescript-version>
set -u
V="$1"
base="$RUNNER_TEMP/tsc-$V"; rm -rf "$base"; mkdir -p "$base"; cd "$base"
echo '{"name":"p","private":true}' > package.json
npm i "typescript@$V" --no-audit --no-fund --loglevel=error >/dev/null 2>&1 || { echo "RESULT $V install-failed"; exit 0; }
echo "typescript installed: $(node -p "require('typescript/package.json').version")"
TSC="node $base/node_modules/typescript/bin/tsc"
[ -f "$base/node_modules/typescript/bin/tsc" ] || TSC="$base/node_modules/.bin/tsc"
mkdir -p proj && cd proj
cfg() { printf '{ "compilerOptions": { "composite": %s, "strict": true, "declaration": true, "emitDeclarationOnly": true, "outDir": "dist" }, "include": ["*.ts"]%s }\n' "$1" "$2"; }
REF=', "references": [{ "path": "../core" }]'
mkdir core left right
cfg true "" > core/tsconfig.json
cfg true "$REF" > left/tsconfig.json
cfg true "$REF" > right/tsconfig.json
echo '{ "files": [], "references": [{ "path": "./left" }, { "path": "./right" }] }' > tsconfig.json
echo 'export const k = 1;' > core/k.ts
printf 'import { k } from "../core/k";\nexport const l = k;\n' > left/l.ts
printf 'import { k } from "../core/k";\nexport const r = k;\n' > right/r.ts
step() { # label, args...
  l="$1"; shift
  out=$($TSC "$@" --pretty false 2>&1); c=$?
  echo "RESULT $V | $l | exit=$c | $(echo "$out" | grep -c 'error TS') errors | $(echo "$out" | grep -o 'TS[0-9]*' | sort -u | tr '\n' ' ')"
  echo "$out" | grep 'error TS' | head -2 | sed 's/^/    /'
}
step "1 tsc -b (all composite)" -b
cfg false "" > core/tsconfig.json
step "2 core set to composite:false, tsc -b" -b
step "3 same again, tsc -b" -b
rm -rf core/dist left/dist right/dist *.tsbuildinfo core/*.tsbuildinfo left/*.tsbuildinfo right/*.tsbuildinfo
step "4 outputs removed, tsc -b" -b
step "5 tsc -p left (no -b)" -p left
cfg true "" > core/tsconfig.json
step "6 FIX: core set back to composite:true, tsc -b" -b
step "7 tsc -b again (up to date)" -b
echo "RESULT $V done"
