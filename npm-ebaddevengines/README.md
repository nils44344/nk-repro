# npm-ebaddevengines

`npm error EBADDEVENGINES` from a `devEngines.packageManager` entry in package.json: (a) in `actions/setup-node`'s cache lookup (`npm config get cache`) when the bundled npm is older than the pinned one, (b) on `npx` / `npm exec` in a project that pins pnpm.

Runs (December 1, 2026, UTC, `ubuntu-latest` = Ubuntu 26.04.1, `actions/setup-node@v7.1.0`): [46576444962](https://github.com/nils44344/nk-repro/actions/runs/46576444962) and [46576603919](https://github.com/nils44344/nk-repro/actions/runs/46576603919) (adds `package-manager-cache: false` and a second setup-node). Logs in [out/](out/). Projects: one folder per `devEngines` value, each with a package-lock.json that has no dependencies.

## (a) setup-node

| Node (bundled npm) | devEngines npm | setup-node | Result |
|---|---|---|---|
| 22 (10.9.9) | `^11.10.0` | `cache: npm` | EBADDEVENGINES at `npm config get cache`, step fails |
| 24 (11.19.1) | `^11.10.0` | `cache: npm` | ok |
| 24 (11.19.1) | `^12.0.0` | `cache: npm` | EBADDEVENGINES, step fails |
| 26 (11.20.0) | `^12.0.0` | `cache: npm` | EBADDEVENGINES, step fails |
| 24 (11.19.1) | `^12.0.0`, `onFail: "warn"` | `cache: npm` | warning only, `npm ci` ok |
| 24 (11.19.1) | `^12.0.0`, `onFail: "ignore"` | `cache: npm` | ok |
| 24 (11.19.1) | `^12.0.0` | no `cache` input | still fails: "Detected npm as the package manager from package.json's packageManager field. Auto caching has been enabled" (run 1) |
| 24 (11.19.1) | `^12.0.0` | `package-manager-cache: false`, `npm install -g npm@12`, then a second setup-node with `cache: npm` | ok (npm 12.2.3, cache saved) |
| 22 (10.9.9) | `^11.10.0` | same with `npm@11` | ok (npm 11.21.3, cache restored) |

`npm config get cache --force` printed `/home/runner/.npm` with exit 0 on the old npm where the plain command failed.

## (b) npx in a pnpm-pinned project (Node 24.22.3)

| npm | devEngines | `npx -y cowsay@1.6.0 hi` / `npm exec` | `npm -v` |
|---|---|---|---|
| 10.9.11, 11.21.3, 12.2.3 | pnpm `^10.0.0` | EBADDEVENGINES Invalid name "pnpm" does not match "npm", exit 1 | ok |
| same | pnpm `^10.0.0`, `onFail: "warn"` | ok | ok |
| same | pnpm `^10.0.0` | `npx --prefix /tmp ...` ok; run from another directory ok | |

Post: https://nilaykabariya.blog/deploy/npm-ebaddevengines-setup-node-cache-npx
