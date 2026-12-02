# npm error code 1: which script failed

GitHub Actions, ubuntu-latest, Node 24.22.3, npm 11.21.3 and 12.2.3, December 2, 2026.

- `cases.sh`, run [46925244898](https://github.com/nils44344/nk-repro/actions/runs/46925244898): a dependency whose postinstall exits 1, a native addon that does not compile, `--foreground-scripts`, `--ignore-scripts`, `npm run build`, node-sass 9.0.0. Logs `npm11.log`, `npm12.log`. (npm 12's `allowScripts` keys written by hand here did not match the local `.tgz` installs, so those npm 12 steps stayed blocked.)
- `cases2.sh`, first try ([46925804770](https://github.com/nils44344/nk-repro/actions/runs/46925804770), logs `r2-npm*.log`) is INVALID: the project folder had the package's name and deleted it (ENOENT). Fixed and re-run as [46925973672](https://github.com/nils44344/nk-repro/actions/runs/46925973672), logs `r3-npm11.log`, `r3-npm12.log`: full output of each failure, `npm run build`, and npm 12 after `npm install-scripts approve`.

Write-up: https://nilaykabariya.blog/fixes/npm-error-code-1-command-failed
