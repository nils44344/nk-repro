# TypeScript 7 readiness board

Every tool and framework that the blog's TypeScript 7 posts tested, re-tested daily on a clean GitHub runner: a minimal project per tool, installed on the newest TypeScript 6 (the control), then the same project on TypeScript 7 `latest`, the 7.x beta or rc, and the `next` nightly. Versions come from the npm dist-tags at run time. Re-run daily by [the workflow](../.github/workflows/ts7-board.yml).

Last run: 2026-12-12, [run log](https://github.com/nils44344/nk-repro/actions/runs/48964981565). Runner: ubuntu-latest (ubuntu26 20261129.15.1), Node v26.13.1, npm 11.20.0.

## Columns

- **TypeScript 6.0 (control)**: `typescript@6.0.3` (newest 6.x release). Every row must pass here, or the test project is broken.
- **TypeScript 7.0 (latest)**: `typescript@7.0.2` (dist-tag latest).
- **TypeScript 7.1 rc**: `typescript@7.1.1-rc` (dist-tag rc).
- **TypeScript 7.2 nightly**: `typescript@7.2.0-dev.20261212.1` (dist-tag next).

## Board

| Tool or framework | TypeScript 6.0 (control)<br>`6.0.3` | TypeScript 7.0 (latest)<br>`7.0.2` | TypeScript 7.1 rc<br>`7.1.1-rc` | TypeScript 7.2 nightly<br>`7.2.0-dev.20261212.1` |
|---|---|---|---|---|
| **tsc (type-check)** | ✅ pass | ✅ pass | ✅ pass | ✅ pass |
| **tsx**<br>tsx 4.23.15 | ✅ pass | ✅ pass | ✅ pass | ✅ pass |
| **Vitest**<br>vitest 5.1.2 | ✅ pass | ✅ pass | ✅ pass | ✅ pass |
| **ts-morph**<br>ts-morph 28.0.0 | ✅ pass | ✅ pass | ✅ pass | ✅ pass |
| **ts-node**<br>ts-node 10.9.2 | ✅ pass | ❌ fail: `TypeError: Cannot read properties of undefined (reading 'fileExists')` | ❌ fail: `TypeError: Cannot read properties of undefined (reading 'fileExists')` | ❌ fail: `TypeError: Cannot read properties of undefined (reading 'fileExists')` |
| **Jest + ts-jest**<br>ts-jest 29.4.15, jest 30.5.2 | ✅ pass | ❌ fail: `The TypeScript compiler "typescript" (version 7.0.2) does not expose the JavaScript compil…` | ❌ fail: `The TypeScript compiler "typescript" (version 7.1.1-rc) does not expose the JavaScript com…` | ❌ fail: `The TypeScript compiler "typescript" (version 7.2.0-dev.20261212.1) does not expose the Ja…` |
| **Jest with jest.config.ts**<br>jest 30.5.2, ts-node 10.9.2 | ✅ pass | ✅ pass | ✅ pass | ✅ pass |
| **typescript-eslint**<br>typescript-eslint 8.75.0, eslint 10.17.0 | ✅ pass | ❌ fail: `typescript-eslint does not support TS 7.0.` | ❌ fail: `typescript-eslint does not support TS 7.0.` | ❌ fail: `typescript-eslint does not support TS 7.0.` |
| **typescript-eslint, type-aware**<br>typescript-eslint 8.75.0, eslint 10.17.0 | ✅ pass | ❌ fail: `typescript-eslint does not support TS 7.0.` | ❌ fail: `typescript-eslint does not support TS 7.0.` | ❌ fail: `typescript-eslint does not support TS 7.0.` |
| **TypeDoc**<br>typedoc 0.28.20 | ✅ pass | ❌ fail: `TypeError: Cannot read properties of undefined (reading 'PropertyDeclaration')` | ❌ fail: `TypeError: Cannot read properties of undefined (reading 'PropertyDeclaration')` | ❌ fail: `TypeError: Cannot read properties of undefined (reading 'PropertyDeclaration')` |
| **webpack + ts-loader**<br>ts-loader 9.6.2, webpack 5.113.0 | ✅ pass | ❌ fail: `TypeError: Cannot read properties of undefined (reading 'fileExists')` | ❌ fail: `TypeError: Cannot read properties of undefined (reading 'fileExists')` | ❌ fail: `TypeError: Cannot read properties of undefined (reading 'fileExists')` |
| **Next.js (latest)**<br>next 16.5.1, react 19.3.1 | ✅ pass | ✅ pass | ✅ pass | ✅ pass |
| **Next.js 15**<br>next 15.5.29, react 19.3.1 | ✅ pass | ❌ fail: `TypeScript 7.0.2 is not supported by this version of Next.js. The TypeScript 7 native comp…` | ❌ fail: `TypeScript 7.1.1-rc is not supported by this version of Next.js. The TypeScript 7 native c…` | ❌ fail: `TypeScript 7.2.0-dev.20261212.1 is not supported by this version of Next.js. The TypeScrip…` |
| **Angular (ng build)**<br>@angular/core 22.3.3, @angular/cli 22.3.1 | ✅ pass | ❌ fail: `✘ [ERROR] Angular compilation initialization failed. [plugin angular-compiler]` | ❌ fail: `✘ [ERROR] Angular compilation initialization failed. [plugin angular-compiler]` | ❌ fail: `✘ [ERROR] Angular compilation initialization failed. [plugin angular-compiler]` |
| **NestJS (nest build)**<br>@nestjs/core 12.6.3, @nestjs/cli 12.0.15 | ✅ pass | ❌ fail: `Error  The installed TypeScript version (7.0.2) does not expose the programmatic compiler …` | ❌ fail: `Error  The installed TypeScript version (7.1.1-rc) does not expose the programmatic compil…` | ❌ fail: `Error  The installed TypeScript version (7.2.0-dev.20261212.1) does not expose the program…` |
| **Vue (vue-tsc)**<br>vue 3.5.47, vue-tsc 3.4.1 | ✅ pass | ❌ fail: `Error [ERR_PACKAGE_PATH_NOT_EXPORTED]: Package subpath './lib/tsc' is not defined by "expo…` | ❌ fail: `Error [ERR_PACKAGE_PATH_NOT_EXPORTED]: Package subpath './lib/tsc' is not defined by "expo…` | ❌ fail: `Error [ERR_PACKAGE_PATH_NOT_EXPORTED]: Package subpath './lib/tsc' is not defined by "expo…` |
| **Nuxt (nuxi typecheck)**<br>nuxt 4.7.1, vue-tsc 3.4.1 | ✅ pass | ❌ fail: `Error [ERR_PACKAGE_PATH_NOT_EXPORTED]: Package subpath './lib/tsc' is not defined by "expo…` | ❌ fail: `Error [ERR_PACKAGE_PATH_NOT_EXPORTED]: Package subpath './lib/tsc' is not defined by "expo…` | ❌ fail: `Error [ERR_PACKAGE_PATH_NOT_EXPORTED]: Package subpath './lib/tsc' is not defined by "expo…` |
| **SvelteKit (svelte-check)**<br>@sveltejs/kit 3.5.2, svelte-check 4.8.0 | ✅ pass | ❌ fail: `Error: svelte-check found TypeScript 7.0.2 as 'typescript' (./svelte/ts7/node_modules/type…` | ❌ fail: `SvelteCheckTs7Error: No Svelte file is part of the TypeScript program of ./svelte/ts7pre/t…` | ❌ fail: `SvelteCheckTs7Error: No Svelte file is part of the TypeScript program of ./svelte/ts7next/…` |
| **Astro (astro check)**<br>astro 7.5.1, @astrojs/check 0.9.12 | ✅ pass | ❌ fail: `10:48:24 [ERROR] [check] astro check does not currently support TypeScript 7.0. To continu…` | ❌ fail: `10:48:28 [ERROR] [check] astro check does not currently support TypeScript 7.0. To continu…` | ❌ fail: `10:48:33 [ERROR] [check] astro check does not currently support TypeScript 7.0. To continu…` |

| Totals | 19 pass | 6 pass, 13 fail | 6 pass, 13 fail | 6 pass, 13 fail |

## Strict `npm install`

Whether npm accepts that TypeScript next to the project's packages without `--force` (their declared peer ranges). When npm refuses, the board installs with `--force` anyway, so the tools' own behaviour is still tested.

| Project | TypeScript 6.0 (control) | TypeScript 7.0 (latest) | TypeScript 7.1 rc | TypeScript 7.2 nightly |
|---|---|---|---|---|
| tools | accepted | refused: `peer typescript@">=4.3 <7" from ts-jest@29.4.15` | refused: `peer typescript@">=4.3 <7" from ts-jest@29.4.15` | refused: `peer typescript@">=4.3 <7" from ts-jest@29.4.15` |
| next-latest | accepted | accepted | accepted | accepted |
| next-15 | accepted | accepted | accepted | accepted |
| angular | accepted | refused: `peer typescript@">=6.0 <6.1" from @angular/build@22.3.1` | refused: `peer typescript@">=6.0 <6.1" from @angular/build@22.3.1` | refused: `peer typescript@">=6.0 <6.1" from @angular/build@22.3.1` |
| nest | accepted | refused: `peer typescript@"^6.0.0" from @nestjs/schematics@12.0.17` | refused: `peer typescript@"^6.0.0" from @nestjs/schematics@12.0.17` | refused: `peer typescript@"^6.0.0" from @nestjs/schematics@12.0.17` |
| vue | accepted | accepted | refused: `peer typescript@">=5.0.0" from vue-tsc@3.4.1` | refused: `peer typescript@">=5.0.0" from vue-tsc@3.4.1` |
| nuxt | accepted | accepted | refused: `peer typescript@">=5.0.0" from vue-tsc@3.4.1` | refused: `peer typescript@">=5.0.0" from vue-tsc@3.4.1` |
| svelte | accepted | refused: `peer typescript@"^5.0.0 \|\| ^6.0.0 \|\| ^7.1.0" from svelte-check@4.8.0` | refused: `peer typescript@"^5.0.0 \|\| ^6.0.0 \|\| ^7.1.0" from svelte-check@4.8.0` | refused: `peer typescript@"^5.0.0 \|\| ^6.0.0 \|\| ^7.1.0" from svelte-check@4.8.0` |
| astro | accepted | refused: `peer typescript@"^5.0.0 \|\| ^6.0.0" from @astrojs/check@0.9.12` | refused: `peer typescript@"^5.0.0 \|\| ^6.0.0" from @astrojs/check@0.9.12` | refused: `peer typescript@"^5.0.0 \|\| ^6.0.0" from @astrojs/check@0.9.12` |

## How to read it

- **✅ pass**: the command in the row exited 0 on that TypeScript version (`tsc --noEmit`, a test run, a lint, or a build).
- **❌ fail**: it exited non-zero. The text is the first line of its output that reads as an error, verbatim (the runner's temp folder is shown as `.`). When a thrown exception further down says more (`TypeError: ...`), it is in `exception`; that, the last output lines and every version are in [latest.json](latest.json).
- **⚠️ setup failed**: the project could not be generated or installed; that says nothing about the tool.
- **The control column must pass.** A row that fails on TypeScript 6 is a broken test project, not a TypeScript 7 result; `control_ok` in latest.json says which.
- ts-morph bundles its own TypeScript, so its row should pass everywhere; it is here because the posts list it.
- `Jest with jest.config.ts` runs a plain JavaScript test: it shows only whether Jest can read a TypeScript config file. Jest 30 tries Node's own type stripping first and falls back to ts-node only if that fails, so this row passes on TypeScript 7 in a package without `"type": "commonjs"`. With that field (which `npm init -y` writes on npm 11) and `export default` in the config, Node's attempt fails, Jest falls back to ts-node, and ts-node crashes on TypeScript 7 (seen in a trial run of this board).

## Method

- One GitHub Actions job per group (tools, Next.js, Angular + NestJS, Vue + Nuxt + SvelteKit + Astro) on `ubuntu-latest`, Node LTS (`lts/*`) and the npm that ships with it.
- Each job reads `npm view typescript dist-tags`, prepares its projects once (no `node_modules`), then for every column copies the project, sets `typescript` to that exact version and installs it fresh: plain `npm install` first (that is the strict-install result), then `--force` if npm refused (`--legacy-peer-deps` only if that fails too; `install` per cell says which). Then it runs every row. Build caches (`.next`, `.angular`, `dist`) are deleted before each command.
- Projects: the tools share one small CommonJS project (one source file, a Jest test, a Vitest test, ESLint configs, a webpack config). Next.js and Vue are hand-made minimal apps; Angular, NestJS, Nuxt, SvelteKit and Astro come from their official generators (`ng new`, `nest new`, `nuxi init`, `sv create`, `create-astro`) with the latest versions.
- A job that fails keeps the previous result for its rows (see `tested` per cell).
- Source: [board.mjs](board.mjs) (the tests), [merge.mjs](merge.mjs) (this page, latest.json, CHANGES.md).

## Data

- [latest.json](latest.json): every cell with status, the first error line, the last output lines, tool versions, the declared TypeScript peer range (`peer_ok` uses npm's rule: a range like `>=5.0.0` does not cover a 7.1 pre-release), the run. `schema: 1`: `columns[]` (id, label, version, source), `rows[]` (id, name, kind, command, control_ok, npm_strict, `cells[columnId]`), `summary`, `environment`, `dist_tags`.
- [CHANGES.md](CHANGES.md): what changed status since the previous run, dated.

## Check one row yourself

```
gh workflow run ts7-board.yml -f only=ts-jest,vue-tsc   # a trial on Actions; publishes nothing
node ts7-board/board.mjs --only ts-jest --out out        # locally
```
