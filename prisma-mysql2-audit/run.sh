# Prisma 7.10.1 + npm audit (GHSA-f763-mv98-7rv9). Needs MySQL at 127.0.0.1:3306, root/root.
export DATABASE_URL="mysql://root:root@127.0.0.1:3306/t"
step(){ echo; echo "=== $*"; "$@"; echo "[exit $?]"; }
mkdir -p /tmp/a && cd /tmp/a && npm init -y >/dev/null
step node -v; step npm -v
step npm i prisma@7.10.1 @prisma/client@7.10.1
step npm ls mysql2 deepmerge-ts
step npm audit --omit=dev
cp package.json /tmp/pkg.before
cat > schema.prisma <<'S'
generator client {
  provider = "prisma-client"
  output   = "./gen"
}
datasource db {
  provider = "mysql"
}
model User {
  id   Int    @id @default(autoincrement())
  name String
}
S
printf 'module.exports = { schema: "schema.prisma", datasource: { url: process.env.DATABASE_URL } };\n' > prisma.config.js
npm pkg set overrides.mysql2=3.25.0 >/dev/null
step npm i
step npm ls mysql2
step npm audit --omit=dev
npm pkg set overrides.effect=3.22.1 >/dev/null
echo "--- now with effect too"
step npm i
step npm ls mysql2 effect
step npm audit --omit=dev
rm -rf node_modules package-lock.json
echo "--- clean reinstall with override"
step npm i
step npm ls mysql2 effect
step npm audit --omit=dev
step npx prisma generate
step npx prisma db push
step npx prisma db pull --print
cat package.json
echo "--- npm audit fix --force on a fresh project, dry run"
mkdir -p /tmp/b && cd /tmp/b && npm init -y >/dev/null && npm i prisma@7.10.1 @prisma/client@7.10.1 >/dev/null 2>&1
step npm audit fix --force --dry-run
echo "--- prisma 8"
step npm view prisma@8.0.1 dependencies
