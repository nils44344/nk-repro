// TypeScript 7 readiness board: for every tool and framework the blog's TypeScript 7 posts tested, build a minimal
// project, and for each column (the newest TypeScript 6 as the control, TypeScript 7 `latest`, the 7.x beta/rc and
// the `next` nightly, read from the npm dist-tags at run time) install it fresh and run the tool's real command.
//
//   node ts7-board/board.mjs --group tools --out board-out        one matrix job (groups: see GROUPS below)
//   node ts7-board/board.mjs --only ts-jest,vue-tsc --out out      a trial: only these rows (any group)
//
// Tool failures are data, not errors: the script exits 0 and writes one JSON file per group.
import { spawnSync } from "node:child_process";
import { createRequire } from "node:module";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { pathToFileURL } from "node:url";

const Q = "--no-audit --no-fund --loglevel=error";
const ENV = {
  ...process.env, CI: "1", NO_COLOR: "1", FORCE_COLOR: "0", NG_CLI_ANALYTICS: "false", NEXT_TELEMETRY_DISABLED: "1",
  ASTRO_TELEMETRY_DISABLED: "1", NUXT_TELEMETRY_DISABLED: "1", npm_config_update_notifier: "false",
};
let WORK = null; // the temp work folder; printed as "." so error lines don't carry runner paths
const W = (f, s) => { fs.mkdirSync(path.dirname(f), { recursive: true }); fs.writeFileSync(f, s); };

function run(cmd, cwd, timeoutSec = 600) {
  const t0 = Date.now();
  // On Linux, coreutils `timeout` kills the whole command (npm, its children); spawnSync's own timeout only
  // kills the shell, which once left an npm install running for 20 minutes.
  const full = process.platform === "win32" ? cmd + " 2>&1"
    : `timeout -k 10 ${timeoutSec} sh -c '${cmd.replace(/'/g, "'\\''")}' 2>&1`;
  const r = spawnSync(full, { cwd, shell: true, encoding: "utf8", env: ENV, input: "",
    timeout: (timeoutSec + 30) * 1000, maxBuffer: 256 * 1024 * 1024 });
  let out = (r.stdout || "").replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "").replace(/\r(?!\n)/g, "\n");
  if (WORK) for (const w of [WORK, WORK.replace(/\\/g, "/")]) out = out.split(w).join(".");
  return { code: r.status, timedOut: r.error?.code === "ETIMEDOUT" || (r.status === null && !!r.signal) || (process.platform !== "win32" && r.status === 124), out,
    secs: Math.round((Date.now() - t0) / 100) / 10 };
}
const sh = (cmd, cwd) => run(cmd, cwd, 120).out.trim();

// The first line that reads like the error, verbatim. Strong patterns (an exception, a TS error code, "does not
// support") win over weak ones ("FAIL", "error") so Jest's "FAIL test/x.test.ts" banner does not hide the message.
// Node's source excerpt (the "file.js:38" line, the code line and the "^" under it) is skipped.
const STRONG = /(\b\w*Error\b|error TS\d+|\bERR_[A-Z_]+|ERR!|\[ERROR\]|does not (support|expose|currently)|not supported|unsupported|is not defined|Cannot |cannot |refus|requires (both|TypeScript|typescript))/;
const WEAK = /(\berror\b|\bfail(ed|ure)?\b|\bFAIL\b|✘|✖|×)/i;
const NOISE = /^(npm (warn|notice)|\s+at\s|\s*\^+\s*$)|\b0 errors?\b|\bno errors\b|Found 0 /i;
const THROWN = /^\s*(?:Uncaught )?([A-Z]\w*(?:Error|Exception)|Error)(?: \[[A-Z_]+\])?: \S/;
function outLines(out) {
  const raw = out.split("\n").map((l) => l.trimEnd()), keep = [];
  for (let i = 0; i < raw.length; i++) {
    if (/\.(m?js|cjs|ts|mts|cts):\d+$/.test(raw[i].trim()) && raw[i + 2] !== undefined && /^\s*\^/.test(raw[i + 2])) { i += 2; continue; }
    if (raw[i].trim() && !NOISE.test(raw[i])) keep.push(raw[i].trim());
  }
  return keep;
}
function firstError(out) {
  const lines = outLines(out);
  return (lines.find((l) => STRONG.test(l)) || lines.find((l) => WEAK.test(l)) || lines.at(-1) || "").slice(0, 400) || null;
}
const thrown = (out) => (outLines(out).find((l) => THROWN.test(l)) || "").slice(0, 400) || null;
const tail = (out, n = 8) => outLines(out).slice(-n).map((l) => l.slice(0, 300));

function pkgJson(dir, name) {
  try { return JSON.parse(fs.readFileSync(path.join(dir, "node_modules", name, "package.json"), "utf8")); } catch { return null; }
}

// ---------------------------------------------------------------------------------------------------- projects
// Each project is prepared once without node_modules (hand-written files, or the framework's own generator), then
// copied and installed fresh for every TypeScript column, so no column inherits another column's install.
const TOOLS_FILES = {
  "tsconfig.json": JSON.stringify({ compilerOptions: { target: "es2022", module: "nodenext", strict: true, isolatedModules: true,
    skipLibCheck: true, types: ["node", "jest"] }, include: ["src", "test-jest"] }),
  "src/index.ts": "export const add = (a: number, b: number): number => a + b;\nconsole.log(add(1, 2));\n",
  "test-jest/add.test.ts": 'import { add } from "../src/index";\ntest("add", () => { expect(add(1, 2)).toBe(3); });\n',
  "test-vitest/add.test.ts": 'import { test, expect } from "vitest";\nimport { add } from "../src/index";\ntest("add", () => { expect(add(1, 2)).toBe(3); });\n',
  "test-js/add.test.js": 'test("plain JS test", () => { expect(1 + 2).toBe(3); });\n',
  "jest.config.cjs": 'module.exports = { preset: "ts-jest", testEnvironment: "node", roots: ["<rootDir>/test-jest"] };\n',
  "jest.config.ts": 'import type { Config } from "jest";\nconst config: Config = { testEnvironment: "node", roots: ["<rootDir>/test-js"] };\nexport default config;\n',
  "eslint.basic.mjs": 'import tseslint from "typescript-eslint";\nexport default [...tseslint.configs.recommended, { ignores: ["**/*.cjs", "**/*.mjs", "dist", "docs"] }];\n',
  "eslint.typed.mjs": 'import tseslint from "typescript-eslint";\nexport default [...tseslint.configs.recommendedTypeChecked,\n  { languageOptions: { parserOptions: { projectService: true, tsconfigRootDir: import.meta.dirname } } },\n  { ignores: ["**/*.cjs", "**/*.mjs", "dist", "docs"] }];\n',
  "tsmorph.cjs": 'const { Project, ts } = require("ts-morph");\nconst p = new Project({ tsConfigFilePath: "tsconfig.json" });\nconst d = p.getPreEmitDiagnostics();\nif (d.length) { console.error(p.formatDiagnosticsWithColorAndContext(d)); process.exit(1); }\nconsole.log("ts-morph: 0 diagnostics (bundled TypeScript " + ts.version + ")");\n',
  "webpack.config.cjs": 'module.exports = { mode: "production", target: "node", entry: "./src/index.ts",\n  module: { rules: [{ test: /\\.ts$/, use: "ts-loader", exclude: /node_modules/ }] },\n  resolve: { extensions: [".ts", ".js"] }, output: { path: __dirname + "/dist-webpack", filename: "main.js" } };\n',
};
const NEXT_FILES = {
  "tsconfig.json": JSON.stringify({ compilerOptions: { target: "ES2017", lib: ["dom", "dom.iterable", "esnext"], allowJs: true,
    skipLibCheck: true, strict: true, noEmit: true, esModuleInterop: true, module: "esnext", moduleResolution: "bundler",
    resolveJsonModule: true, isolatedModules: true, jsx: "preserve", incremental: true, plugins: [{ name: "next" }] },
    include: ["next-env.d.ts", "**/*.ts", "**/*.tsx", ".next/types/**/*.ts"], exclude: ["node_modules"] }),
  "app/layout.tsx": 'import type { ReactNode } from "react";\nexport default function RootLayout({ children }: { children: ReactNode }) {\n  return (<html lang="en"><body>{children}</body></html>);\n}\n',
  "app/page.tsx": "export default function Page() {\n  const n: number = 3;\n  return <p>{n}</p>;\n}\n",
};
const dev = (...names) => Object.fromEntries(names.map((n) => [n, "latest"]));
const PROJECTS = {
  // pkg: a hand-written package.json without "type" (npm init writes "type": "commonjs", which Turbopack rejects).
  tools: { files: TOOLS_FILES, pkg: { devDependencies: dev("@types/node", "@types/jest", "jest", "ts-jest", "vitest", "tsx",
    "ts-morph", "ts-node", "typescript-eslint", "eslint", "typedoc", "webpack", "webpack-cli", "ts-loader") } },
  "next-latest": { files: NEXT_FILES, pkg: { dependencies: dev("next", "react", "react-dom"), devDependencies: dev("@types/react", "@types/node") } },
  "next-15": { files: NEXT_FILES, pkg: { dependencies: { next: "15", react: "19", "react-dom": "19" }, devDependencies: { "@types/react": "19", "@types/node": "latest" } } },
  angular: { gen: "npx -y @angular/cli@latest new app --defaults --skip-git --skip-tests --ssr=false --skip-install" },
  nest: { gen: "npx -y @nestjs/cli@latest new app --package-manager npm --skip-git --skip-install" },
  vue: { files: { "src/App.vue": '<script setup lang="ts">\nconst n: number = 1\n</script>\n<template><p>{{ n }}</p></template>\n',
    "tsconfig.json": JSON.stringify({ compilerOptions: { strict: true, module: "esnext", moduleResolution: "bundler", jsx: "preserve",
      noEmit: true, skipLibCheck: true }, include: ["src/**/*.vue"] }) }, pkg: { devDependencies: dev("vue", "vue-tsc") } },
  nuxt: { gen: "npx -y nuxi@latest init app --template minimal --packageManager npm --no-install --no-gitInit", addDev: dev("vue-tsc") },
  svelte: { gen: "npx -y sv@latest create app --template minimal --types ts --no-add-ons --no-install", post: "npx --no -- svelte-kit sync" },
  astro: { gen: "npx -y create-astro@latest app --template minimal --no-install --no-git --yes", addDev: dev("@astrojs/check") },
};

function prepare(proj, base) {
  const P = PROJECTS[proj];
  fs.mkdirSync(base, { recursive: true });
  if (P.gen) {
    const g = run(P.gen, base, 600);
    const app = path.join(base, "app");
    if (!fs.existsSync(path.join(app, "package.json"))) return { error: "project generator failed: " + (firstError(g.out) || `exit ${g.code}`) };
    base = app;
  }
  for (const [f, s] of Object.entries(P.files || {})) W(path.join(base, f), s);
  const pj = path.join(base, "package.json");
  const pkg = P.pkg ? { name: `ts7-board-${proj}`, private: true, ...P.pkg } : JSON.parse(fs.readFileSync(pj, "utf8"));
  pkg.devDependencies = { ...(pkg.devDependencies || {}), ...(P.addDev || {}) };
  fs.writeFileSync(pj, JSON.stringify(pkg, null, 2));
  fs.rmSync(path.join(base, "node_modules"), { recursive: true, force: true });
  fs.rmSync(path.join(base, "package-lock.json"), { force: true });
  return { dir: base };
}

// Fresh install with this TypeScript: strict first (does npm accept it next to the project's peer ranges?), then
// --force if npm refused (--force keeps peer deps installed, unlike --legacy-peer-deps, which once made Vitest look
// broken), and --legacy-peer-deps only if --force fails too. `method` records which one installed it.
function install(proj, dir, ts) {
  const pj = path.join(dir, "package.json"), pkg = JSON.parse(fs.readFileSync(pj, "utf8"));
  if (pkg.dependencies?.typescript) delete pkg.dependencies.typescript;
  pkg.devDependencies = { ...(pkg.devDependencies || {}), typescript: ts };
  fs.writeFileSync(pj, JSON.stringify(pkg, null, 2));
  let r = run(`npm install ${Q}`, dir, 300);
  // npm's useful line is "peer typescript@"<range>" from <package>@<version>", not its first "code ERESOLVE" line.
  const peer = (r.out.match(/peer typescript@("[^"]*"|\S+) from \S+/) || [])[0];
  const res = { strict: r.code === 0 ? "ok" : "refused", error: r.code === 0 ? null : r.timedOut ? "npm install timed out" : peer || firstError(r.out),
    method: "npm install", secs: r.secs };
  for (const flag of ["--force", "--legacy-peer-deps"]) {
    if (r.code === 0) break;
    fs.rmSync(path.join(dir, "node_modules"), { recursive: true, force: true });
    fs.rmSync(path.join(dir, "package-lock.json"), { force: true });
    r = run(`npm install ${flag} ${Q}`, dir, 240);
    res.method = `npm install ${flag}`;
    res.secs = Math.round((res.secs + r.secs) * 10) / 10;
  }
  const got = pkgJson(dir, "typescript")?.version;
  if (r.code !== 0 || got !== ts) res.fail = r.timedOut ? "npm install timed out" : r.code !== 0 ? firstError(r.out) : `installed typescript ${got}`;
  else if (PROJECTS[proj].post) run(PROJECTS[proj].post, dir, 120);
  return res;
}

// ---------------------------------------------------------------------------------------------------- rows
// kind: what the command proves. pkgs: versions recorded with each result. peer: package whose declared
// peerDependencies.typescript range is recorded. clean: folders removed before each run so no cache answers.
const ROWS = [
  { id: "tsc", name: "tsc (type-check)", project: "tools", kind: "type-check", cmd: "npx --no -- tsc --noEmit -p .", pkgs: ["typescript"] },
  { id: "tsx", name: "tsx", project: "tools", kind: "run", cmd: "npx --no -- tsx src/index.ts", pkgs: ["tsx"] },
  { id: "vitest", name: "Vitest", project: "tools", kind: "test", cmd: "npx --no -- vitest run --dir test-vitest", pkgs: ["vitest"] },
  { id: "ts-morph", name: "ts-morph", project: "tools", kind: "type-check", cmd: "node tsmorph.cjs", pkgs: ["ts-morph"] },
  { id: "ts-node", name: "ts-node", project: "tools", kind: "run", cmd: "npx --no -- ts-node src/index.ts", pkgs: ["ts-node"], peer: "ts-node" },
  { id: "ts-jest", name: "Jest + ts-jest", project: "tools", kind: "test", cmd: "npx --no -- jest -c jest.config.cjs", pkgs: ["ts-jest", "jest"], peer: "ts-jest" },
  { id: "jest-config-ts", name: "Jest with jest.config.ts", project: "tools", kind: "test", cmd: "npx --no -- jest -c jest.config.ts", pkgs: ["jest", "ts-node"], peer: "ts-node" },
  { id: "typescript-eslint", name: "typescript-eslint", project: "tools", kind: "lint", cmd: "npx --no -- eslint -c eslint.basic.mjs src", pkgs: ["typescript-eslint", "eslint"], peer: "typescript-eslint" },
  { id: "typescript-eslint-typed", name: "typescript-eslint, type-aware", project: "tools", kind: "lint", cmd: "npx --no -- eslint -c eslint.typed.mjs src", pkgs: ["typescript-eslint", "eslint"], peer: "typescript-eslint" },
  { id: "typedoc", name: "TypeDoc", project: "tools", kind: "build", cmd: "npx --no -- typedoc src/index.ts --out docs", pkgs: ["typedoc"], peer: "typedoc", clean: ["docs"] },
  { id: "ts-loader", name: "webpack + ts-loader", project: "tools", kind: "build", cmd: "npx --no -- webpack --config webpack.config.cjs", pkgs: ["ts-loader", "webpack"], peer: "ts-loader", clean: ["dist-webpack"] },
  { id: "next-latest", name: "Next.js (latest)", project: "next-latest", kind: "build", cmd: "npx --no -- next build", pkgs: ["next", "react"], clean: [".next"] },
  { id: "next-15", name: "Next.js 15", project: "next-15", kind: "build", cmd: "npx --no -- next build", pkgs: ["next", "react"], clean: [".next"] },
  { id: "angular", name: "Angular (ng build)", project: "angular", kind: "build", cmd: "npx --no -- ng build", pkgs: ["@angular/core", "@angular/cli", "@angular/compiler-cli"], peer: "@angular/compiler-cli", clean: [".angular", "dist"] },
  { id: "nestjs", name: "NestJS (nest build)", project: "nest", kind: "build", cmd: "npx --no -- nest build", pkgs: ["@nestjs/core", "@nestjs/cli"], clean: ["dist"] },
  { id: "vue-tsc", name: "Vue (vue-tsc)", project: "vue", kind: "type-check", cmd: "npx --no -- vue-tsc --noEmit", pkgs: ["vue", "vue-tsc"], peer: "vue-tsc" },
  { id: "nuxt", name: "Nuxt (nuxi typecheck)", project: "nuxt", kind: "type-check", cmd: "npx --no -- nuxi typecheck", pkgs: ["nuxt", "vue-tsc"], peer: "vue-tsc" },
  { id: "svelte-check", name: "SvelteKit (svelte-check)", project: "svelte", kind: "type-check", cmd: "npx --no -- svelte-check", pkgs: ["@sveltejs/kit", "svelte-check"], peer: "svelte-check" },
  { id: "astro-check", name: "Astro (astro check)", project: "astro", kind: "type-check", cmd: "npx --no -- astro check", pkgs: ["astro", "@astrojs/check"], peer: "@astrojs/check" },
];
// One matrix job per group, sized so each job takes a few minutes.
const GROUPS = { tools: ["tools"], next: ["next-latest", "next-15"], "ng-nest": ["angular", "nest"],
  "vue-family": ["vue", "nuxt", "svelte", "astro"] };

// ---------------------------------------------------------------------------------------------------- columns
// npm's own copy of semver, so the board needs no install of its own.
function semverLib() {
  const bin = path.dirname(process.execPath);
  for (const d of [path.join(bin, "node_modules", "npm"), path.join(bin, "..", "lib", "node_modules", "npm"),
    path.join(sh("npm root -g"), "npm")]) {
    try { return createRequire(path.join(d, "package.json"))("semver"); } catch { /* next */ }
  }
  throw new Error("semver not found next to npm");
}
function columns(semver) {
  const tags = JSON.parse(sh("npm view typescript dist-tags --json"));
  const all = JSON.parse(sh("npm view typescript versions --json"));
  const stable = all.filter((v) => semver.valid(v) && !semver.prerelease(v));
  const latest = tags.latest;
  const pre = Object.entries(tags).filter(([t, v]) => ["rc", "beta"].includes(t) && semver.valid(v) && semver.gt(v, latest))
    .sort((a, b) => semver.rcompare(a[1], b[1]))[0];
  const mm = (v) => `${semver.major(v)}.${semver.minor(v)}`;
  const cols = [
    { id: "ts6", label: `TypeScript ${mm(semver.maxSatisfying(stable, "6.x"))} (control)`, source: "newest 6.x release", version: semver.maxSatisfying(stable, "6.x") },
    { id: "ts7", label: `TypeScript ${mm(latest)} (latest)`, source: "dist-tag latest", version: latest },
  ];
  if (pre) cols.push({ id: "ts7pre", label: `TypeScript ${mm(pre[1])} ${pre[0]}`, source: `dist-tag ${pre[0]}`, version: pre[1] });
  if (tags.next && semver.valid(tags.next)) cols.push({ id: "ts7next", label: `TypeScript ${mm(tags.next)} nightly`, source: "dist-tag next", version: tags.next });
  return { cols, tags };
}

// ---------------------------------------------------------------------------------------------------- main
function arg(name, def = null) { const i = process.argv.indexOf(`--${name}`); return i > 0 ? process.argv[i + 1] : def; }

function main() {
  const group = arg("group"), only = arg("only"), outDir = path.resolve(arg("out", "board-out"));
  // --group picks a matrix job's rows; --only (row or project ids, or "all") narrows them for a trial.
  if (group && !GROUPS[group]) { console.error(`--group must be one of ${Object.keys(GROUPS).join(", ")}`); process.exit(2); }
  if (!group && !only) { console.error("give --group or --only"); process.exit(2); }
  let rows = group ? ROWS.filter((r) => GROUPS[group].includes(r.project)) : ROWS;
  if (only && only !== "all") {
    const want = new Set(only.split(",").map((s) => s.trim()).filter(Boolean));
    rows = rows.filter((r) => want.has(r.id) || want.has(r.project));
  }
  if (!rows.length) { console.log("no rows to run"); return; }
  const semver = semverLib();
  const { cols, tags } = columns(semver);
  console.log("columns:", cols.map((c) => `${c.id}=${c.version}`).join(" "));
  const work = fs.mkdtempSync(path.join(process.env.RUNNER_TEMP || os.tmpdir(), "ts7b-"));
  WORK = work;
  const results = [], installs = [];

  for (const proj of [...new Set(rows.map((r) => r.project))]) {
    const prows = rows.filter((r) => r.project === proj);
    console.log(`\n=== ${proj}`);
    const prep = prepare(proj, path.join(work, proj, "base"));
    if (prep.error) console.log(prep.error);
    const seen = new Map();
    for (const col of cols) {
      const cell = (extra) => ({ col: col.id, ts_requested: col.version, ...extra });
      if (prep.error) {
        for (const r of prows) results.push({ id: r.id, ...cell({ status: "setup-fail", error: prep.error.slice(0, 400) }) });
        continue;
      }
      if (seen.has(col.version)) { // same version as another column: copy, don't re-run
        for (const r of results.filter((x) => x.col === seen.get(col.version) && prows.some((p) => p.id === x.id)))
          results.push({ ...r, col: col.id });
        continue;
      }
      seen.set(col.version, col.id);
      const dir = path.join(work, proj, col.id);
      fs.cpSync(prep.dir, dir, { recursive: true });
      const ins = install(proj, dir, col.version);
      installs.push({ project: proj, col: col.id, ts: col.version, strict: ins.strict, error: ins.error, method: ins.method, secs: ins.secs });
      console.log(`${col.id} install ${col.version}: strict ${ins.strict}, ${ins.method}, ${ins.secs}s${ins.error ? " | " + ins.error : ""}`);
      if (ins.fail) {
        for (const r of prows) results.push({ id: r.id, ...cell({ status: "setup-fail", error: `TypeScript ${col.version} install failed: ${ins.fail}` }) });
        fs.rmSync(dir, { recursive: true, force: true });
        continue;
      }
      const tsHere = pkgJson(dir, "typescript")?.version || null;
      for (const r of prows) {
        for (const c of r.clean || []) fs.rmSync(path.join(dir, c), { recursive: true, force: true });
        const x = run(r.cmd, dir, 300);
        const status = x.timedOut ? "timeout" : x.code === 0 ? "pass" : "fail";
        const versions = Object.fromEntries(r.pkgs.map((p) => [p, pkgJson(dir, p)?.version || null]));
        const peer = r.peer ? pkgJson(dir, r.peer)?.peerDependencies?.typescript ?? null : null;
        const error = status === "pass" ? null : x.timedOut ? "timed out after 300 s" : firstError(x.out) || `(no output; exit code ${x.code})`;
        const exc = status === "pass" ? null : thrown(x.out);
        results.push({ id: r.id, ...cell({ ts: tsHere, status, exit: x.code, secs: x.secs, error,
          exception: exc && exc !== error ? exc : null, tail: status === "pass" ? [] : tail(x.out), versions, peer_range: peer,
          peer_ok: peer ? semver.satisfies(tsHere || col.version, peer, { includePrerelease: true }) : null,
          install: ins.method }) });
        console.log(`${col.id} ${tsHere} ${r.id}: ${status} (${x.secs}s)${error ? " | " + error : ""}${exc && exc !== error ? " | " + exc : ""}`);
      }
      fs.rmSync(dir, { recursive: true, force: true });
    }
  }
  const meta = { group: group || "only", os: `${os.type()} ${os.release()}`, image: process.env.ImageOS || null,
    image_version: process.env.ImageVersion || null, node: process.version, npm: sh("npm -v"),
    date: new Date().toISOString().slice(0, 10), run: process.env.GITHUB_RUN_ID || null, columns: cols, dist_tags: tags };
  fs.mkdirSync(outDir, { recursive: true });
  const f = path.join(outDir, `${only ? "only-" + (group || "all") : group}.json`);
  fs.writeFileSync(f, JSON.stringify({ meta, results, installs }, null, 1));
  console.log(`\nwrote ${f}: ${results.length} results`);
  fs.rmSync(work, { recursive: true, force: true });
}

export { ROWS, GROUPS };
if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) main();
