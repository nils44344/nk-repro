// Which Prisma 7 schema features does Prisma 8.0.1's prisma7Schema() accept? One `prisma contract emit` per feature.
import { writeFileSync, mkdirSync, readFileSync } from 'node:fs';
import { execSync } from 'node:child_process';
const sh = (c) => { try { return { code: 0, out: execSync(c, { encoding: 'utf8', stdio: 'pipe', timeout: 120000 }) }; } catch (e) { return { code: e.status, out: (e.stdout || '') + (e.stderr || '') }; } };
const gen = (extra = '') => `generator client {\n  provider = "prisma-client"\n  output   = "../generated/prisma"\n${extra}}\n\ndatasource db {\n  provider = "postgresql"\n}\n\n`;
const M = (body, rest = '') => `model Item {\n  id   Int    @id @default(autoincrement())\n  name String\n${body}}\n${rest}`;
const cases = {
  'baseline': [M('')],
  'FIX: GIN index without ops': [M('  tags Json\n  @@index([tags], type: Gin)\n')],
  'partial unique (where)': [M('  deleted Boolean @default(false)\n  @@unique([name], where: { deleted: false })\n'), '  previewFeatures = ["partialIndexes"]\n'],
  'partial index (raw where)': [M('  deleted Boolean @default(false)\n  @@index([name], where: raw("deleted = false"))\n'), '  previewFeatures = ["partialIndexes"]\n'],
  '@@index with type: Hash': [M('  @@index([name], type: Hash)\n')],
  '@@index with sort: Desc': [M('  @@index([name(sort: Desc)])\n')],
  '@@index with ops (Gin)': [M('  tags Json\n  @@index([tags(ops: JsonbPathOps)], type: Gin)\n')],
  '@@map and @map': [M('  age Int @map("age_years")\n  @@map("items")\n')],
  '@db.VarChar / @db.Decimal / @db.Timestamptz': [M('  code String @db.VarChar(10)\n  price Decimal @db.Decimal(10, 2)\n  at DateTime @db.Timestamptz(3)\n')],
  '@updatedAt': [M('  updated DateTime @updatedAt\n')],
  '@default(cuid()) / uuid() / now()': [M('  a String @default(cuid())\n  b String @default(uuid())\n  c DateTime @default(now())\n')],
  '@default(dbgenerated())': [M('  u String @default(dbgenerated("gen_random_uuid()")) @db.Uuid\n')],
  'enum with @map': [M('  role Role @default(USER)\n', 'enum Role {\n  USER  @map("user")\n  ADMIN\n  @@map("role_t")\n}\n')],
  'implicit many-to-many': [M('  tags Tag[]\n', 'model Tag {\n  id    Int    @id @default(autoincrement())\n  items Item[]\n}\n')],
  'relation with onDelete/onUpdate': [M('  ownerId Int\n  owner User @relation(fields: [ownerId], references: [id], onDelete: Cascade, onUpdate: Restrict)\n', 'model User {\n  id    Int    @id\n  items Item[]\n}\n')],
  'self relation': [M('  parentId Int?\n  parent Item? @relation("tree", fields: [parentId], references: [id])\n  kids Item[] @relation("tree")\n')],
  'composite @@id': [`model Item {\n  a Int\n  b Int\n  @@id([a, b])\n}\n`],
  'Unsupported() type': [M('  geo Unsupported("point")?\n')],
  '@ignore / @@ignore': [M('  secret String @ignore\n', 'model Old {\n  id Int\n  @@ignore\n}\n')],
  'multiSchema @@schema': [`model Item {\n  id Int @id\n  @@schema("app")\n}\n`, '', '  schemas  = ["app"]\n'],
  'view block': [M('', 'view ItemView {\n  id Int @unique\n}\n'), '  previewFeatures = ["views"]\n'],
  'scalar list String[]': [M('  labels String[] @default([])\n')],
  'BigInt / Bytes / Json default': [M('  big BigInt @default(0)\n  raw Bytes?\n  meta Json @default("{}")\n')],
  'fullTextSearchPostgres preview': [M(''), '  previewFeatures = ["fullTextSearchPostgres"]\n'],
  'driverAdapters preview': [M(''), '  previewFeatures = ["driverAdapters"]\n'],
  'relationMode = "prisma"': [M(''), '', '  relationMode = "prisma"\n'],
};
writeFileSync('prisma.config.ts', `import { definePrismaConfig } from "prisma/config";
import { defineConfig as ormConfig, postgres18, postgresDriver, prisma7Schema } from "@prisma/orm-postgres/config";

export default definePrismaConfig({
  orm: ormConfig({
    contract: prisma7Schema("prisma/schema.prisma", { requiredCapabilities: [...postgres18, ...postgresDriver], output: "generated/contract.json" }),
  }),
});
`);
mkdirSync('prisma', { recursive: true });
console.log('prisma', sh('npx prisma --version').out.trim(), '| orm-postgres', JSON.parse(readFileSync('node_modules/@prisma/orm-postgres/package.json')).version, '| node', process.version);
for (const [name, [models, genX = '', dsX = '']] of Object.entries(cases)) {
  let s = gen(genX) + models;
  if (dsX) s = s.replace('provider = "postgresql"\n', 'provider = "postgresql"\n' + dsX);
  writeFileSync('prisma/schema.prisma', s);
  const r = sh('npx prisma contract emit');
  const codes = [...r.out.matchAll(/\[((?:PSL|CONTRACT|CLI)\.[A-Z0-9_]+)\]([^\n]*)/g)];
  console.log(`RESULT | ${name} | exit=${r.code} | ${[...new Set(codes.map((m) => m[1]))].join(' ')}`);
  if (r.code !== 0 || codes.length) console.log(r.out.replace(/\x1b\[[0-9;]*m/g, '').split('\n').filter((l) => l.trim()).slice(0, 14).map((l) => '    ' + l).join('\n'));
}

// Native Prisma 8 schema: can it declare the partial indexes prisma7Schema rejects?
writeFileSync('prisma/contract.prisma', `// use prisma-8

capabilities {
  +postgres18
  +postgresDriver
}

model Item {
  id      Int     @id @default(autoincrement())
  name    String
  deleted Boolean @default(false)

  @@index([name], unique: true, where: sql\`deleted = false\`)
}
`);
writeFileSync('prisma.config.ts', `import { definePrismaConfig } from "prisma/config";
import { defineConfig as ormConfig } from "@prisma/orm-postgres/config";

export default definePrismaConfig({ orm: ormConfig({ contract: "prisma/contract.prisma" }) });
`);
const n = sh('npx prisma contract emit');
console.log(`RESULT | native contract.prisma partial unique index | exit=${n.code}`);
try { const c = JSON.parse(readFileSync('prisma/contract.json')); console.log('    contract.json has where clause:', JSON.stringify(c).includes('deleted = false')); } catch (e) { console.log('    no contract.json', e.code); }
console.log(n.out.replace(/\x1b\[[0-9;]*m/g, '').split('\n').filter((l) => l.trim()).slice(-8).map((l) => '    ' + l).join('\n'));
