# Node 27 alpha picked as "latest": actions/setup-node, nodeenv, pyright-python, pre-commit, nvm, n

Repro for a tested blog post. Workflow: `.github/workflows/node27-alpha.yml` (workflow_dispatch only), scripts
`nodeenv.sh`, `pyright.sh`, `precommit.sh`.

Main run: **46454445735** (https://github.com/nils44344/nk-repro/actions/runs/46454445735), commit e648b52, started
2026-11-30 15:47:53 UTC, finished 15:48:34 UTC, conclusion success (jobs are green by design; results are the
`RESULT` lines). First run 46454116925 (commit ecf3e64) had a broken pre-commit hook config (a `language: node` hook
needs `additional_dependencies` or a package.json) and an nvm result read in the wrong shell; both fixed for the main
run. Its other results match the main run.

Files: `out/run-<id>.log` (full log from `gh run view --log`), `out/run-<id>-results.txt` (RESULT, Acquiring,
ValueError and nvm lines only).

## State of nodejs.org/dist/index.json (read 2026-11-30 15:44 UTC)
Top entries: v27.0.0-alpha.0.2.0 (2026-11-25), v27.0.0-alpha.0.1.1 (2026-11-16), v27.0.0-alpha.0.1.0 (2026-11-12),
v27.0.0-alpha.0.0.0 (2026-10-29), then v26.13.1 (2026-11-10, lts Lithium).

## Environment (from the logs)
ubuntu-latest = ubuntu-26.04, image 20261122.9.1; preinstalled node v24.22.3. Python 3.13.18 (actions/setup-python@v6).
actions/setup-node@v7.1.0; nodeenv 1.10.0, 1.11.0, 1.11.1, 1.12.0; pyright (PyPI) 1.1.414; pre-commit 4.7.0;
nvm v0.41.0; n v12.0.0.

## Results (run 46454445735)
| Tool | Setting | Result |
|---|---|---|
| setup-node@v7.1.0 | `node-version: latest` | installs v27.0.0-alpha.0.2.0 (npm 12.2.3) |
| setup-node@v7.1.0 | `node-version: current` | installs v27.0.0-alpha.0.2.0 |
| setup-node@v7.1.0 | `node-version: node` | installs v27.0.0-alpha.0.2.0 |
| setup-node@v7.1.0 | `node-version: lts/*` | v26.13.1 |
| setup-node@v7.1.0 | `node-version: 26` | v26.13.1 |
| nodeenv 1.10.0 / 1.11.0 | default, `--node=latest` | exit 1, `ValueError: invalid literal for int() with base 10: '0-alpha'` |
| nodeenv 1.10.0 / 1.11.0 | `--node=lts`, `--node=26.13.1` | exit 0, v26.13.1 |
| nodeenv 1.11.1 / 1.12.0 | default, latest, lts, 26.13.1 | exit 0, v26.13.1 |
| pyright 1.1.414 + nodeenv 1.10.0, `PYRIGHT_PYTHON_GLOBAL_NODE=0` | no pin | exit 1, ValueError then `RuntimeError: nodeenv failed` |
| same | `PYRIGHT_PYTHON_NODE_VERSION=lts` / `26.13.1` | exit 0 |
| same | `pyright[nodejs]` | exit 0 |
| pyright 1.1.414 + nodeenv 1.12.0 | no pin | exit 0 (nodeenv installs 26.13.1) |
| pre-commit 4.7.0 + nodeenv 1.10.0, no system node | `language: node`, no language_version | exit 3, ValueError inside `-mnodeenv` |
| same | `language_version: lts` / `26.13.1` | Passed |
| pre-commit 4.7.0 + nodeenv 1.12.0 | no language_version | Passed |
| nvm v0.41.0 | `nvm install node`, `nvm install --lts` | v26.13.1 (not hit) |
| n v12.0.0 | `n install latest` | v26.13.1 (not hit) |

Not tested: macOS and Windows runners, other setup-node majors, pyright via npm, nvm-windows, fnm, volta, asdf/mise,
Docker `node:latest` images.
