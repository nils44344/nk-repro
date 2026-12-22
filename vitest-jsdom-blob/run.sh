#!/usr/bin/env bash
# usage: run.sh <vitest> <jsdom>
rm -rf work && mkdir work && cp blob.test.js work/ && cd work
echo '{"type":"module"}' > package.json
npm install -D "vitest@$1" "jsdom@$2" --no-audit --no-fund >/dev/null 2>&1 || { echo "INSTALL FAILED"; exit 0; }
echo "installed: vitest $(node -p "require('./node_modules/vitest/package.json').version") jsdom $(node -p "require('./node_modules/jsdom/package.json').version")"
NO_COLOR=1 npx vitest run 2>&1 | head -40
echo "RESULT vitest=$1 jsdom=$2 exit=${PIPESTATUS[0]}"
