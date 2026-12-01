# NestJS 12 on TypeScript 7

`cases.sh` runs `nest new` (latest @nestjs/cli), copies the app once per case, installs a TypeScript version and runs:
`nest build`, `tsc -p tsconfig.build.json`, `nest build -b swc`, `nest build -b swc --type-check`, `nest build -b rspack`,
`npm test`, `npm run test:e2e`, `nest start --watch`; where a build passes it starts `dist/main.js` and requests `/`.

Run 46617635084 (1 Dec 2026, ubuntu-latest, Node 24.22.3, npm 11.19.1, @nestjs/cli 12.0.15, @nestjs/schematics 12.0.17):

| Case | Result |
|---|---|
| `npm i -D typescript@7` | ERESOLVE: peer typescript@"^6.0.0" from @nestjs/schematics@12.0.17 |
| TS 7.0.2 (`--legacy-peer-deps`): nest build, -b swc, -b swc --type-check, -b rspack, start --watch | "does not expose the programmatic compiler API" |
| TS 7.0.2: `tsc -p tsconfig.build.json` + `node dist/main.js` | builds, Hello World! |
| TS 7.0.2: `npm test`, `npm run test:e2e` (vitest 4) | pass |
| TS 7.1.0-beta and 7.1.0-dev.20261201.1: nest build, -b swc | same compiler API error |
| side-by-side (`@typescript/native` = TS 7, `typescript` = @typescript/typescript6): nest build | builds, Hello World!, tsc -v 7.0.2 |

`run.log` is the full log of that run. Post: https://nilaykabariya.blog/fixes/nestjs-typescript-7-nest-build-compiler-api
