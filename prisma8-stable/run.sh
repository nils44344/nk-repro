#!/bin/bash
# Prisma 8 stable: what a Prisma 7 project gets now that `latest` is 8, and whether the pin still works.
W=${W:-/tmp/p8}; rm -rf $W; mkdir -p $W; cd $W
export CI=1
step(){ echo; echo "=================== $* ==================="; }
run(){ echo "\$ $*"; timeout 120 "$@" 2>&1 | tail -8; echo "exit=${PIPESTATUS[0]}"; }
step "dist-tags and versions"
for p in prisma @prisma/client @prisma/prisma7; do echo "$p: $(npm view $p dist-tags.latest) (published $(npm view $p time.modified))"; done
node -v; npm -v
step "Prisma 7 project schema, then npm i prisma @prisma/client (no version)"
mkdir app && cd app; npm init -y >/dev/null; mkdir prisma
printf 'generator client {\n  provider = "prisma-client-js"\n}\n\ndatasource db {\n  provider = "postgresql"\n}\n\nmodel User {\n  id    Int    @id @default(autoincrement())\n  email String @unique\n}\n' > prisma/schema.prisma
npm i -D prisma --no-audit --no-fund --loglevel=error 2>&1 | tail -3; npm i @prisma/client --no-audit --no-fund --loglevel=error 2>&1 | tail -3
npm ls prisma @prisma/client --depth=0
run npx prisma --version
run npx prisma generate
run npx prisma migrate dev --name init
run npx prisma db push
run npx prisma validate
step "the pin: npm i -D prisma@7"
npm i -D prisma@7 --no-audit --no-fund --loglevel=error 2>&1 | tail -3; npm ls prisma @prisma/client --depth=0; grep -A4 Dependencies package.json
run npx prisma generate
step "empty folder: npx -y prisma generate, then npx -y prisma@7 --version"
mkdir ../empty && cd ../empty
run npx -y prisma generate
run npx -y prisma@7 --version
step "prisma init on latest"
mkdir ../init && cd ../init; npm init -y >/dev/null
run npx -y prisma@latest init
ls -a; cat package.json | grep -A3 scripts; head -20 prisma.config.ts 2>/dev/null
echo; echo "== done $(date)"
