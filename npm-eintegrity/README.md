# npm error code EINTEGRITY: cause by cause

`cases.sh` reproduces four causes of `npm error code EINTEGRITY` and tries the usual fixes on each, printing every command's output and exit code. Workflow: `.github/workflows/npm-eintegrity.yml` (Node 24, npm 11 and npm 12).

Run [46867906367](https://github.com/nils44344/nk-repro/actions/runs/46867906367), December 2, 2026: npm 11.21.3 and 12.2.3 gave the same results. Logs: `npm11.log`, `npm12.log`.

| Cause | npm ci | cache clean --force, then ci | npm install | npm install pkg@version, then ci |
|---|---|---|---|---|
| Wrong hash in package-lock.json | EINTEGRITY | EINTEGRITY | EINTEGRITY | passes |
| Same version republished (Verdaccio 7.1.3) | passes with the OLD content (warm cache) | EINTEGRITY | EINTEGRITY | passes |
| Damaged file in the npm cache | --offline: ENOTCACHED; online: passes | - | - | - |
| lockfileVersion 1, wrong sha1 | EINTEGRITY | - | - | - |

Write-up: https://nilaykabariya.blog/fixes/npm-error-code-eintegrity-integrity-checksum-failed
