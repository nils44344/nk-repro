#!/usr/bin/env bash
# NestJS 12 on TypeScript 7: install, build, test paths. Usage: cases.sh  (Node on PATH)
set +e
W=/tmp/nest; mkdir -p $W; cd $W
echo "===== node $(node -v), npm $(npm -v)"
echo "\$ npm view typescript dist-tags.latest dist-tags.beta dist-tags.next"; npm view typescript dist-tags.latest dist-tags.beta dist-tags.next
echo "\$ npm view @nestjs/cli version"; npm view @nestjs/cli version
echo "\$ npm view @nestjs/schematics version peerDependencies"; npm view @nestjs/schematics version peerDependencies
echo "\$ npm view @nestjs/cli peerDependencies"; npm view @nestjs/cli peerDependencies
npx -y @nestjs/cli@latest new base --package-manager npm --skip-git > /tmp/new.log 2>&1; echo "nest new exit=$?"
cd $W/base && node -e "const p=require('./package.json');console.log('as generated:',JSON.stringify({type:p.type,typescript:p.devDependencies.typescript,cli:p.devDependencies['@nestjs/cli'],schematics:p.devDependencies['@nestjs/schematics'],core:p.dependencies['@nestjs/core'],vitest:p.devDependencies.vitest,scripts:p.scripts}))"
cat nest-cli.json; npm ls @nestjs/cli @nestjs/schematics @nestjs/core typescript 2>/dev/null | head -12
startcheck () {
  M=$(find dist -name main.js | grep -v node_modules | head -1); echo "built entry: $M"
  [ -z "$M" ] && { echo "START: no main.js"; return; }
  node "$M" > /tmp/start.log 2>&1 & P=$!; sleep 5
  echo "GET / -> $(curl -s -m 5 localhost:3000/)"; kill $P 2>/dev/null; wait $P 2>/dev/null
  grep -E "successfully started|Error" /tmp/start.log | head -3
}
step () { echo "\$ $*"; bash -c "$*" > /tmp/step.log 2>&1; E=$?; grep -v "^\s*$" /tmp/step.log | sed 's/\x1b\[[0-9;]*m//g' | tail -${TAILN:-8}; echo "exit=$E"; }
newcase () { echo; echo "----- CASE $1"; rm -rf $W/$1; cp -r $W/base $W/$1; cd $W/$1; rm -rf dist; }
tryall () {  # build and test paths on whatever typescript is installed
  step npx tsc -v
  step npx nest build
  rm -rf dist; step npx tsc -p tsconfig.build.json; startcheck
  rm -rf dist; step npx nest build -b swc; startcheck
  rm -rf dist; step npx nest build -b swc --type-check
  rm -rf dist; step npx nest build -b rspack
  TAILN=5 step npm test; TAILN=5 step npm run test:e2e
  step timeout 25 npm run start:dev
}

newcase plain-install
TAILN=30 step npm i -D typescript@7 --no-audit --no-fund
step npx tsc -v

newcase ts7-legacy-peer-deps
step npm i -D typescript@7 @swc/cli @swc/core @rspack/core @rspack/cli --legacy-peer-deps --no-audit --no-fund
tryall

newcase ts-beta
step npm i -D typescript@beta @swc/cli @swc/core --legacy-peer-deps --no-audit --no-fund
step npx tsc -v; step npx nest build; rm -rf dist; step npx nest build -b swc; startcheck

newcase ts-next
step npm i -D typescript@next @swc/cli @swc/core --legacy-peer-deps --no-audit --no-fund
step npx tsc -v; step npx nest build; rm -rf dist; step npx nest build -b swc; startcheck

newcase side-by-side
step 'npm i -D "@typescript/native@npm:typescript@7" "typescript@npm:@typescript/typescript6@^6.0.2" --no-audit --no-fund'
step "rm -rf node_modules && npm i --no-audit --no-fund"
step npx tsc -v; step npx nest build; startcheck; TAILN=4 step npm test
step 'grep -E "\"typescript\"|native" package.json'
echo "===== END"
