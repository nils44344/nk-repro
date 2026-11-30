// Merge the group files written by board.mjs into latest.json, README.md and CHANGES.md.
//
//   node ts7-board/merge.mjs <dir with group json files>
//
// The group files come from jobs that installed and ran third-party packages, so they are treated as untrusted
// data: every field is checked or cleaned, and nothing from them is executed. Rows missing from this run (a job
// that failed) keep their previous cells, with the older `tested` date.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { ROWS, GROUPS } from "./board.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = process.env.GITHUB_REPOSITORY || "nils44344/nk-repro";
const STATUSES = { pass: "The command exited 0", fail: "The command failed; `error` is the first error line it printed",
  timeout: "The command ran out of time (300 s per command, 240 s per install)", "setup-fail": "The project could not be created or installed; not a verdict on the tool" };
const COL_IDS = ["ts6", "ts7", "ts7pre", "ts7next"];

const clean = (s, n = 400) => (s == null ? null : String(s).replace(/[\u0000-\u001f\u007f]/g, " ").trim().slice(0, n) || null);
const ver = (s) => (typeof s === "string" && /^[0-9A-Za-z.+_-]{1,60}$/.test(s) ? s : null);
const range = (s) => (typeof s === "string" && /^[0-9A-Za-z.*^~<>=|_ -]{1,120}$/.test(s) ? s : null);
const md = (s) => String(s ?? "").replace(/[|`<>]/g, "'").replace(/\[/g, "(").replace(/\]/g, ")");
// Inside a code span only backticks and the table pipe need escaping, so error lines stay verbatim.
const code = (s, n) => { const t = String(s ?? ""); return "`" + (t.length > n ? t.slice(0, n) + "…" : t).replace(/`/g, "'").replace(/\|/g, "\\|") + "`"; };

function readGroups(src) {
  const files = fs.readdirSync(src, { recursive: true }).map((f) => path.join(src, String(f)))
    .filter((f) => f.endsWith(".json") && !path.basename(f).startsWith("only"));
  const out = [];
  for (const f of files.sort()) {
    try {
      const d = JSON.parse(fs.readFileSync(f, "utf8"));
      if (!GROUPS[d.meta?.group]) throw new Error("unknown group");
      out.push(d);
    } catch (e) { console.log(`skip ${f}: ${e.message}`); }
  }
  return out;
}

function main() {
  const groups = readGroups(process.argv[2]);
  const latestPath = path.join(HERE, "latest.json");
  let old = null;
  try { old = JSON.parse(fs.readFileSync(latestPath, "utf8")); } catch { /* first run */ }
  const oldRows = Object.fromEntries((old?.rows || []).map((r) => [r.id, r]));
  const today = new Date().toISOString().slice(0, 10);
  const runId = process.env.GITHUB_RUN_ID || null;
  const runUrl = runId ? `https://github.com/${REPO}/actions/runs/${runId}` : null;

  // Columns: take the first group's (every job reads the dist-tags itself; a nightly published mid-run is noted).
  const m0 = groups[0]?.meta || {};
  const columns = (m0.columns || []).filter((c) => COL_IDS.includes(c.id) && ver(c.version))
    .map((c) => ({ id: c.id, label: clean(c.label, 60), source: clean(c.source, 40), version: c.version }));
  const colIds = columns.map((c) => c.id);
  const env = { runner: "ubuntu-latest", image: clean(m0.image, 40), image_version: clean(m0.image_version, 40),
    os: clean(m0.os, 80), node: ver(m0.node), npm: ver(m0.npm) };
  const distTags = Object.fromEntries(Object.entries(m0.dist_tags || {}).filter(([k, v]) => /^[a-z0-9-]{1,40}$/.test(k) && ver(v)));

  const fresh = {}, strict = {};
  for (const g of groups) {
    for (const r of g.results || []) {
      if (!ROWS.some((x) => x.id === r.id) || !colIds.includes(r.col)) continue;
      const status = Object.keys(STATUSES).includes(r.status) ? r.status : "fail";
      const versions = Object.fromEntries(Object.entries(r.versions || {}).filter(([k]) => /^[@a-z0-9/._-]{1,60}$/.test(k)).map(([k, v]) => [k, ver(v)]));
      (fresh[r.id] ||= {})[r.col] = {
        status, ts: ver(r.ts) || ver(r.ts_requested), error: status === "pass" ? null : clean(r.error),
        exception: status === "pass" ? null : clean(r.exception), install: clean(r.install, 60),
        tail: Array.isArray(r.tail) ? r.tail.slice(0, 8).map((l) => clean(l, 300)).filter(Boolean) : [],
        versions, peer_range: range(r.peer_range), peer_ok: typeof r.peer_ok === "boolean" ? r.peer_ok : null,
        exit: Number.isInteger(r.exit) ? r.exit : null, secs: typeof r.secs === "number" ? r.secs : null,
        tested: /^\d{4}-\d\d-\d\d$/.test(g.meta.date) ? g.meta.date : today, run: runUrl };
    }
    for (const i of g.installs || []) {
      if (!colIds.includes(i.col) || typeof i.project !== "string") continue;
      (strict[i.project] ||= {})[i.col] = { ts: ver(i.ts), strict: i.strict === "ok" ? "ok" : "refused", error: clean(i.error), method: clean(i.method, 60) };
    }
  }

  const changes = [];
  const rows = ROWS.map((def) => {
    const prev = oldRows[def.id];
    const cells = {};
    for (const c of colIds) {
      const e = fresh[def.id]?.[c] || prev?.cells?.[c] || null;
      if (!e) continue;
      cells[c] = e;
      const was = prev?.cells?.[c];
      if (was && fresh[def.id]?.[c] && was.status !== e.status) {
        const col = columns.find((x) => x.id === c);
        changes.push(`- **${def.name}** on ${col.label} (${e.ts}): ${was.status} -> **${e.status}**` +
          (e.error ? `: ${code(e.error, 200)}` : ""));
      }
    }
    // Tool version moves, read from the control column (the same install every day).
    const nowV = cells.ts6?.versions || {}, wasV = prev?.cells?.ts6?.versions || {};
    for (const [p, v] of Object.entries(nowV)) {
      if (p !== "typescript" && v && wasV[p] && wasV[p] !== v && fresh[def.id]?.ts6) changes.push(`- ${def.name}: \`${p}\` ${wasV[p]} -> ${v}`);
    }
    const st = strict[def.project] || prev?.npm_strict || {};
    return { id: def.id, name: def.name, kind: def.kind, project: def.project, command: def.cmd.replace(/npx --no -- /g, "npx "),
      control_ok: cells.ts6 ? cells.ts6.status === "pass" : null,
      npm_strict: Object.fromEntries(Object.entries(st).filter(([c]) => colIds.includes(c))), cells };
  });
  for (const c of columns) {
    const was = old?.columns?.find((x) => x.id === c.id);
    if (was && was.version !== c.version) changes.push(`- Column ${c.label}: TypeScript ${was.version} -> ${c.version}`);
  }
  const dedupe = [...new Set(changes)];

  const summary = Object.fromEntries(colIds.map((c) => [c, rows.reduce((a, r) => {
    const s = r.cells[c]?.status || "not-run"; a[s] = (a[s] || 0) + 1; return a; }, {})]));
  const latest = { schema: 1, generated: today, run: runUrl, run_id: runId, environment: env, dist_tags: distTags,
    columns, statuses: STATUSES, summary, rows };
  fs.writeFileSync(latestPath, JSON.stringify(latest, null, 1) + "\n");

  // CHANGES.md: newest first, one dated section per run that changed something.
  const chPath = path.join(HERE, "CHANGES.md");
  const head = "# Changes on the TypeScript 7 readiness board\n\nOne line each time a row changes status in a column, " +
    "a tool ships a new version, or a column moves to a new TypeScript version. Newest first.\n";
  let body = fs.existsSync(chPath) ? fs.readFileSync(chPath, "utf8").split("\n").slice(3).join("\n") : "";
  const lines = old ? dedupe : [`- First run: ${rows.length} rows on ${columns.map((c) => `${c.label} ${c.version}`).join(", ")}.`];
  if (lines.length) body = `\n## ${today}\n\n` + lines.join("\n") + (runUrl ? `\n\n[Run log](${runUrl})` : "") + "\n" + body;
  fs.writeFileSync(chPath, head + body.replace(/\n{3,}/g, "\n\n"));

  fs.writeFileSync(path.join(HERE, "README.md"), readme(latest));
  console.log(`${rows.length} rows; summary ${JSON.stringify(summary)}; ${lines.length} change lines`);
}

function cellText(r, c) {
  const e = r.cells[c];
  if (!e) return "not run";
  if (e.status === "pass") return "✅ pass";
  if (e.status === "setup-fail") return "⚠️ setup failed";
  return `❌ ${e.status}` + (e.error ? `: ${code(e.error, 90)}` : "");
}

function readme(L) {
  const cols = L.columns, out = [];
  const P = (...x) => out.push(...x);
  P("# TypeScript 7 readiness board", "",
    "Every tool and framework that the blog's TypeScript 7 posts tested, re-tested daily on a clean GitHub runner: " +
    "a minimal project per tool, installed on the newest TypeScript 6 (the control), then the same project on " +
    "TypeScript 7 `latest`, the 7.x beta or rc, and the `next` nightly. Versions come from the npm dist-tags at run time. " +
    "Re-run daily by [the workflow](../.github/workflows/ts7-board.yml).", "",
    `Last run: ${L.generated}` + (L.run ? `, [run log](${L.run})` : "") +
    `. Runner: ubuntu-latest (${L.environment.image || "?"} ${L.environment.image_version || ""}), Node ${L.environment.node}, npm ${L.environment.npm}.`, "",
    "## Columns", "",
    ...cols.map((c) => `- **${c.label}**: \`typescript@${c.version}\` (${c.source}).` + (c.id === "ts6" ? " Every row must pass here, or the test project is broken." : "")),
    "", "## Board", "",
    "| Tool or framework | " + cols.map((c) => `${c.label}<br>\`${c.version}\``).join(" | ") + " |",
    "|---|" + cols.map(() => "---|").join(""));
  for (const r of L.rows) {
    const v = r.cells.ts6?.versions || Object.values(r.cells)[0]?.versions || {};
    const tv = Object.entries(v).filter(([p, x]) => p !== "typescript" && x).slice(0, 2).map(([p, x]) => `${p} ${x}`).join(", ");
    P(`| **${r.name}**${tv ? `<br>${md(tv)}` : ""} | ` + cols.map((c) => cellText(r, c.id)).join(" | ") + " |");
  }
  P("", "| Totals | " + cols.map((c) => Object.entries(L.summary[c.id] || {}).map(([s, n]) => `${n} ${s}`).join(", ")).join(" | ") + " |", "");
  P("## Strict `npm install`", "",
    "Whether npm accepts that TypeScript next to the project's packages without `--force` (their declared peer ranges). " +
    "When npm refuses, the board installs with `--force` anyway, so the tools' own behaviour is still tested.", "",
    "| Project | " + cols.map((c) => c.label).join(" | ") + " |", "|---|" + cols.map(() => "---|").join(""));
  for (const p of [...new Set(L.rows.map((r) => r.project))]) {
    const st = L.rows.find((r) => r.project === p).npm_strict || {};
    P(`| ${p} | ` + cols.map((c) => !st[c.id] ? "" : st[c.id].strict === "ok" ? "accepted" :
      `refused${st[c.id].error ? `: ${code(st[c.id].error, 80)}` : ""}`).join(" | ") + " |");
  }
  P("", "## How to read it", "",
    "- **✅ pass**: the command in the row exited 0 on that TypeScript version (`tsc --noEmit`, a test run, a lint, or a build).",
    "- **❌ fail**: it exited non-zero. The text is the first line of its output that reads as an error, verbatim " +
    "(the runner's temp folder is shown as `.`). When a thrown exception further down says more (`TypeError: ...`), it is in " +
    "`exception`; that, the last output lines and every version are in [latest.json](latest.json).",
    "- **⚠️ setup failed**: the project could not be generated or installed; that says nothing about the tool.",
    "- **The control column must pass.** A row that fails on TypeScript 6 is a broken test project, not a TypeScript 7 result; " +
    "`control_ok` in latest.json says which.",
    "- ts-morph bundles its own TypeScript, so its row should pass everywhere; it is here because the posts list it.",
    "- `Jest with jest.config.ts` runs a plain JavaScript test: it shows only whether Jest can read a TypeScript config file. " +
    "Jest 30 tries Node's own type stripping first and falls back to ts-node only if that fails, so this row passes on " +
    "TypeScript 7 in a package without `\"type\": \"commonjs\"`. With that field (which `npm init -y` writes on npm 11) and " +
    "`export default` in the config, Node's attempt fails, Jest falls back to ts-node, and ts-node crashes on TypeScript 7 " +
    "(seen in a trial run of this board).", "",
    "## Method", "",
    "- One GitHub Actions job per group (tools, Next.js, Angular + NestJS, Vue + Nuxt + SvelteKit + Astro) on `ubuntu-latest`, " +
    "Node LTS (`lts/*`) and the npm that ships with it.",
    "- Each job reads `npm view typescript dist-tags`, prepares its projects once (no `node_modules`), then for every column " +
    "copies the project, sets `typescript` to that exact version and installs it fresh: plain `npm install` first (that is the " +
    "strict-install result), then `--force` if npm refused (`--legacy-peer-deps` only if that fails too; `install` per cell says which). " +
    "Then it runs every row. Build caches (`.next`, `.angular`, `dist`) are deleted before each command.",
    "- Projects: the tools share one small CommonJS project (one source file, a Jest test, a Vitest test, ESLint configs, " +
    "a webpack config). Next.js and Vue are hand-made minimal apps; Angular, NestJS, Nuxt, SvelteKit and Astro come from " +
    "their official generators (`ng new`, `nest new`, `nuxi init`, `sv create`, `create-astro`) with the latest versions.",
    "- A job that fails keeps the previous result for its rows (see `tested` per cell).",
    "- Source: [board.mjs](board.mjs) (the tests), [merge.mjs](merge.mjs) (this page, latest.json, CHANGES.md).", "",
    "## Data", "",
    "- [latest.json](latest.json): every cell with status, the first error line, the last output lines, tool versions, " +
    "the declared TypeScript peer range (`peer_ok` uses npm's rule: a range like `>=5.0.0` does not cover a 7.1 pre-release), the run. `schema: 1`: `columns[]` (id, label, version, source), " +
    "`rows[]` (id, name, kind, command, control_ok, npm_strict, `cells[columnId]`), `summary`, `environment`, `dist_tags`.",
    "- [CHANGES.md](CHANGES.md): what changed status since the previous run, dated.", "",
    "## Check one row yourself", "", "```",
    "gh workflow run ts7-board.yml -f only=ts-jest,vue-tsc   # a trial on Actions; publishes nothing",
    "node ts7-board/board.mjs --only ts-jest --out out        # locally", "```", "");
  return out.join("\n");
}

main();
