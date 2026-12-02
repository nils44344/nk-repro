# Vite "error while updating dependencies"

Three rounds on GitHub Actions (ubuntu-latest, Node 24.22.3, Vite 8.4.1 and 7.3.8), December 2, 2026:

- `cases.sh`: the causes (a dependency with a syntax error; a dependency importing a package that is not installed), restart, `--force`. Run [46868152546](https://github.com/nils44344/nk-repro/actions/runs/46868152546), logs `vite8.log`, `vite7.log`.
- `cases2.sh`: JSX in a dependency's `.js`, `esbuildOptions.loader`, `rolldownOptions.moduleTypes`, `exclude`. Run [46869449443](https://github.com/nils44344/nk-repro/actions/runs/46869449443), logs `r2-vite8.log`, `r2-vite7.log`.
- `cases3.sh`: what cleared it (fixed version + restart, exclude, installing the missing package). Run [46869837256](https://github.com/nils44344/nk-repro/actions/runs/46869837256), logs `r3-vite8.log`, `r3-vite7.log`.

Workflow: `.github/workflows/vite-updating-deps.yml` (input `script`). Requests are made with curl, not a browser.

Write-up: https://nilaykabariya.blog/fixes/vite-error-while-updating-dependencies
