# codex-catalog: which Codex CLI releases list a model in their built-in catalog

Backs the post https://nilaykabariya.blog/agents/codex-gpt-6-3-astra-missing-model-picker

## What it does
For each `@openai/codex` version in `.github/workflows/codex-catalog.yml` it installs the package into its own folder
(`npm install --prefix`), sets an empty `CODEX_HOME`, and runs:

    codex --version
    codex debug models --bundled

`probe.mjs` parses the JSON and prints the model count, every slug and whether `gpt-6.3-astra` is among them.
No login, no API key, no network call to OpenAI: the bundled list ships inside the package.

## Run it
GitHub -> Actions -> codex-catalog -> Run workflow (or `gh workflow run codex-catalog.yml`). It runs on `windows-latest`
and `ubuntu-latest`. To test another model or version, change the `for v in ...` list and the slug in `probe.mjs`.

## Result of run 49236605965 (14 Dec 2026, Windows Server 2025 and Ubuntu)
| Codex CLI | models | gpt-6.3-astra |
|---|---|---|
| 0.174.0, 0.175.0, 0.176.0, 0.176.1, 0.177.0, 0.177.1 | 14 | no |
| 0.177.3, 0.177.4 | 15 | yes |
(0.177.2 does not exist on npm.) Same result on both operating systems.

## Not covered
The Codex Desktop picker, the Microsoft Store package, WSL, a signed-in account, the model list the app fetches from the
server (`codex debug models` without `--bundled`) and the `model_catalog_json` workaround.
