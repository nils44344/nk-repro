#!/usr/bin/env bash
# NestJS on TypeScript 7: which build and test paths work. Usage: cases.sh  (Node on PATH)
set +e
W=/tmp/nest; mkdir -p $W; cd $W
echo "===== node $(node -v), npm $(npm -v)"
echo "\$ npm view typescript dist-tags"; npm view typescript dist-tags 2>&1
echo "\$ npm view @nestjs/cli version"; npm view @nestjs/cli version
npx -y @nestjs/cli@latest new base --package-manager npm --skip-git > /tmp/new.log 2>&1; echo "nest new exit=$?"; tail -3 /tmp/new.log
cd $W/base && node -e "const p=require('./package.json');console.log('as generated:',JSON.stringify({typescript:p.devDependencies.typescript,cli:p.devDependencies['@nestjs/cli'],core:p.dependencies['@nestjs/core'],jest:p.devDependencies.jest,tsjest:p.devDependencies['ts-jest']}))"
startcheck () {  # start the built app and fetch /
  M=$(find dist -name main.js | grep -v node_modules | head -1); echo "built entry: $M"
  [ -z "$M" ] && { echo "START: no main.js"; return; }
  node "$M" > /tmp/start.log 2>&1 & P=$!; sleep 5
  echo "GET / -> $(curl -s -m 5 localhost:3000/)"; kill $P 2>/dev/null; wait $P 2>/dev/null
  grep -E "successfully started|Error" /tmp/start.log | head -3
}
step () { echo "\$ $*"; bash -c "$*" > /tmp/step.log 2>&1; E=$?; grep -v "^\s*$" /tmp/step.log | tail -${TAILN:-8}; echo "exit=$E"; }
newcase () { echo; echo "----- CASE $1"; rm -rf $W/$1; cp -r $W/base $W/$1; cd $W/$1; rm -rf dist; }

newcase as-generated
step npx tsc -v; step npx nest build; startcheck; TAILN=4 step npm test; TAILN=4 step npm run test:e2e

newcase ts7
step npm i -D typescript@7 --no-audit --no-fund; step npx tsc -v
step npx nest build
step npx nest build --webpack
step npx tsc -p tsconfig.build.json; startcheck
TAILN=10 step npm test

newcase ts7-swc
step npm i -D typescript@7 @swc/cli @swc/core --no-audit --no-fund; step npx tsc -v
step npx nest build -b swc; startcheck
rm -rf dist; step npx nest build -b swc --type-check
step npx tsc --noEmit -p tsconfig.json

newcase ts7-swc-jest
step npm i -D typescript@7 @swc/core @swc/jest --no-audit --no-fund
node -e "const fs=require('fs');const p=require('./package.json');p.jest.transform={'^.+\\.(t|j)s\$':'@swc/jest'};fs.writeFileSync('package.json',JSON.stringify(p,null,2))"
grep -A2 '"transform"' package.json
TAILN=6 step npm test
node -e "const fs=require('fs');const f='test/jest-e2e.json';const j=JSON.parse(fs.readFileSync(f));j.transform={'^.+\\.(t|j)s\$':'@swc/jest'};fs.writeFileSync(f,JSON.stringify(j,null,2))"
TAILN=6 step npm run test:e2e

newcase ts-next
step npm i -D typescript@next @swc/cli @swc/core --no-audit --no-fund; step npx tsc -v
step npx nest build
step npx nest build -b swc; startcheck

newcase side-by-side
step 'npm i -D "@typescript/native@npm:typescript@7" "typescript@npm:@typescript/typescript6@^6.0.2" --no-audit --no-fund'
step "rm -rf node_modules && npm i --no-audit --no-fund"
step npx tsc -v; step npx nest build; startcheck; TAILN=4 step npm test
echo "===== END"
