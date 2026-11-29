# Codex install.ps1: "The path cannot be traversed because it contains an untrusted mount point"

For the post [Codex "untrusted mount point" on Windows: what causes it, and a fix](https://nilaykabariya.blog/agents/codex-untrusted-mount-point-windows).

The workflow `.github/workflows/codex-untrusted-mount-point.yml` runs on `windows-latest` (Windows Server 2025,
NT 10.0.26100, 24H2). It takes `scripts/install/install.ps1` from openai/codex at `rust-v0.172.0`. The public
`https://chatgpt.com/codex/install.ps1` (it redirects to releases.openai.com) had the same 1,266 lines of code, plus a
signature block, on November 30, 2026. Every install sets `CODEX_RELEASE=0.172.0` and `CODEX_NON_INTERACTIVE=1`.
No OpenAI account or key is used.

`-Enforce` turns on Windows RedirectionGuard for the PowerShell process that runs the installer
(`SetProcessMitigationPolicy`, `ProcessRedirectionTrustPolicy`, `EnforceRedirectionTrust`). With it on, Windows
refuses to follow a junction that a non-admin account created.

Cases A to D (`case.ps1`, each on its own fresh runner): install twice, remove only the `bin` junction, install twice more.

| Case | Who runs the installer | RedirectionGuard | Result |
|---|---|---|---|
| A | runner admin (elevated) | off | 4 of 4 installs OK |
| B | runner admin (elevated) | on | 4 of 4 installs OK |
| C | standard user `reprouser` | off | 4 of 4 installs OK |
| D | standard user `reprouser` | on | install 1: `Cannot find path ...\current\bin` (install.ps1 line 716); installs 2 to 4: `Exception calling "ResolveDirectory" with "1" argument(s): "The path cannot be traversed because it contains an untrusted mount point"` (line 723, `Ensure-Junction`) |

Case E (`step.ps1`, one runner): the standard user installs with RedirectionGuard off, so both junctions
(`%LOCALAPPDATA%\Programs\OpenAI\Codex\bin` and `%USERPROFILE%\.codex\packages\standalone\current`) belong to a
standard user. Then, from processes with RedirectionGuard on:

1. `codex.exe` through the `bin` junction: PowerShell says the path "is not recognized"; `codex.exe` at the real
   release path (`releases\0.172.0-x86_64-pc-windows-msvc\bin`) prints `codex-cli 0.172.0`.
2. Reinstall: the same exception at line 723.
3. The runner admin deletes and recreates both junctions with `mklink /J` (same targets).
4. `codex.exe` through `bin`: `codex-cli 0.172.0`. Reinstall: finished. `codex.exe` through `bin` again: `codex-cli 0.172.0`.

Not tested: what turns RedirectionGuard on for a real user's PowerShell or SSH session; an update to a newer Codex
version over admin-made junctions; Windows 11 client editions (the runner is Windows Server 2025).

Runs: [46297725358](https://github.com/nils44344/nk-repro/actions/runs/46297725358) (all cases; outputs in `out/`).
Earlier runs 46297184786, 46297312616 and 46297474962 fixed the harness (user creation, the child's environment).
