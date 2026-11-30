# actions/setup-python on ubuntu-latest (Ubuntu 26.04): "The version '3.9' ... was not found"

Reproduction of the error for the post on nilaykabariya.blog. Workflow: [`.github/workflows/ubuntu-2604-setup-python.yml`](../.github/workflows/ubuntu-2604-setup-python.yml) (workflow_dispatch only, free hosted runners).

## The error, verbatim

From the job log of `runs-on: ubuntu-latest` + `actions/setup-python@v7` + `python-version: '3.9'` (run 46345527448):

```
Version 3.9 was not found in the local cache
##[error]The version '3.9' with architecture 'x64' was not found for Ubuntu 26.04.
The list of all available versions can be found here: https://raw.githubusercontent.com/actions/python-versions/main/versions-manifest.json
```

Note the capital `U`: the real message says `Ubuntu 26.04`, not `ubuntu 26.04` (the lowercase form is how it appears in the issue thread and the research notes). Same message for `3.8`. The failing step is `Run actions/setup-python@v7`.

## Runs (date: 2026-11-30 UTC)

| Run | Started (UTC) | What |
|---|---|---|
| [46345527448](https://github.com/nils44344/nk-repro/actions/runs/46345527448) | 03:11 | cases 1-3 (24 cells), case 5 (fail-fast), first pass of the fixes (the two uv jobs failed because the tag `astral-sh/setup-uv@v10` does not exist) |
| [46346235736](https://github.com/nils44344/nk-repro/actions/runs/46346235736) | 03:18 | all fixes again with `astral-sh/setup-uv@v10.4.0`, plus the matrix suggested in the issue thread |

Runner images (from the "Runner Image" block of each job log):

- `ubuntu-latest`: `Image: ubuntu-26.04`, version `20261122.9.1`, `Ubuntu 26.04.1 LTS`. So the rollout had finished: the label resolved to 26.04 on 2026-11-30.
- `ubuntu-26.04`: the same image, `20261122.9.1`.
- `ubuntu-24.04`: `20261122.23.1`, `Ubuntu 24.04.5 LTS`.
- Runner Image Provisioner: `20261111.635`.

## Cases 1-3: which Python versions install (setup-python v7, x64)

Each cell is one job. "ok" means setup-python succeeded, `python --version` printed the version shown, and `pip install requests` + `import requests` worked. Full lines: [out/cases-matrix.txt](out/cases-matrix.txt).

| python-version | ubuntu-latest (26.04) | ubuntu-26.04 | ubuntu-24.04 |
|---|---|---|---|
| 3.8 | FAIL (error above) | FAIL | 3.8.18, ok |
| 3.9 | FAIL (error above) | FAIL | 3.9.25, ok |
| 3.10 | 3.10.22, ok | 3.10.22, ok | 3.10.22, ok |
| 3.11 | 3.11.18, ok | 3.11.18, ok | 3.11.18, ok |
| 3.12 | 3.12.16, ok | 3.12.16, ok | 3.12.16, ok |
| 3.13 | 3.13.18, ok | 3.13.18, ok | 3.13.18, ok |
| 3.14 | 3.14.10, ok | 3.14.10, ok | 3.14.10, ok |
| 3.15 | 3.15.2, ok | 3.15.2, ok | 3.15.2, ok |

Case 1 reproduced. Case 2: `ubuntu-24.04` downloads 3.9.25 from the manifest ("Version 3.9 is available for downloading", "Successfully set up CPython (3.9.25)"). Case 3: on 26.04 only 3.8 and 3.9 fail. Error lines: [out/error-3.9-3.8-ubuntu-latest.txt](out/error-3.9-3.8-ubuntu-latest.txt).

### Why (manifest read on 2026-11-30)

[`versions-manifest.json`](https://github.com/actions/python-versions/blob/main/versions-manifest.json) has linux 26.04 builds only for 3.10 and newer (3.10.20-22, 3.11.15-18, 3.12.13-16, 3.13.13-18, 3.14.6-10, 3.15.0-3.15.2 plus pre-releases, 3.16 alphas). Python 3.8 and 3.9 have linux builds for 16.04 to 24.04 only. The image's tool cache has no 3.9 either ("not found in the local cache"). Listing: [out/manifest-26.04.txt](out/manifest-26.04.txt). I did not run exact old patch pins (for example `3.12.4`); by the manifest they have no 26.04 build.

## Case 4: fixes for 3.9 on ubuntu-latest

Run 46346235736, [out/fixes.txt](out/fixes.txt).

| Fix | Works? | `python --version` | `pip install requests` + import |
|---|---|---|---|
| a. `runs-on: ubuntu-24.04` + setup-python 3.9 | yes | 3.9.25 | yes (requests 2.32.5) |
| b. `astral-sh/setup-uv@v10.4.0` (uv 0.13.10), `uv python install 3.9`, `uv venv --python 3.9`, `uv pip install requests` | yes, on 26.04 | 3.9.25 (inside the venv) | yes (2.32.5) |
| b2. `setup-uv` with `python-version: '3.9'`, then `uv venv` | yes, on 26.04 | venv prints 3.9.25; a bare `python --version` before activating the venv prints 3.14.4 (system Python) | yes (2.32.5) |
| c. `container: python:3.9` on ubuntu-latest | yes (the container is Debian 13 trixie) | 3.9.25 | yes (2.32.5) |
| d. `check-latest: true` | no, same error | n/a | n/a |
| d. `allow-prereleases: true` | no, same error | n/a | n/a |
| e. deadsnakes PPA + `apt install python3.9` | no: `E: Package 'python3.9' has no installation candidate` (PPA added, no 3.9 for `resolute`) | n/a | n/a |
| e. issue-thread matrix (3.9 on `ubuntu-24.04`, 3.10-3.14 on `ubuntu-latest`) | yes, all six legs | 3.9.25 on 24.04, the rest as in the table above | yes |

`check-latest` and `allow-prereleases` are not relevant: there is no 3.9 build for 26.04 at all and 3.9 has no pre-release. Both were run to confirm, and neither changes the result.

## Case 5: does one failing version fail the whole matrix?

`failfast` job: `ubuntu-latest`, matrix `3.9, 3.10, 3.11, 3.12, 3.13, 3.14`, default `fail-fast` (true), plus a `sleep 45` after setup. Output: [out/failfast.txt](out/failfast.txt).

- 3.9 leg: failure at setup-python.
- The other five legs: `cancelled`, even though 3.10, 3.11 and 3.13 had installed fine (setup-python success, the sleep step cancelled). 3.12 and 3.14 were cancelled while still in setup.
- Annotations on the run page: `The version '3.9' with architecture 'x64' was not found for Ubuntu 26.04.`, `The strategy configuration was canceled because "failfast._3_9" failed` (on the cancelled legs) and `The operation was canceled.`
- Workflow run conclusion: failure.
- With `fail-fast: false` (the `cases` job) the other legs finish. Four of its 24 cells show `setup=failure` (3.8 and 3.9 on `ubuntu-latest` and `ubuntu-26.04`).

The `cases` job's setup step has `continue-on-error: true`, so those cells show green; the result is in the log line (`setup=failure`). In a normal workflow the job turns red.

## Contradictions with the research notes

- The exact message is `...was not found for Ubuntu 26.04.` with a capital U, not `ubuntu 26.04` (the notes and the issue comment use lowercase). A search for the lowercase string may miss real logs.
- The log has a second line after the error: `The list of all available versions can be found here: ...versions-manifest.json`.
- The notes say the manifest has no 26.04 builds for 3.8/3.9 "or older patch pins such as 3.12.4". The 3.8/3.9 half is confirmed by runs. The patch-pin half is confirmed only from the manifest (3.12 starts at 3.12.13 for 26.04), not by a run.
- The runner-images#14748 comment that quotes the error, with a table of available versions, is from an AI-run account ("Posted by CyberNative AI LLC, an AI-run company"). Its table is out of date: the manifest now has newer patches (3.14 up to 3.14.10, and so on). It tested in containers, but its claim that `uv python install 3.9` works holds up on the real runner. Only two of the 154 comments mention Python, both from that account; the rest are about the rollout, kernel, Java and similar.
- "3.15 if present": present and installs (3.15.2 stable).
- `astral-sh/setup-uv@v10` has no floating major tag. Use `v10.4.0`.
- Not in the notes: with setup-uv's `python-version` input the bare `python` is still the system Python (3.14.4); only `uv venv` / `uv run` use 3.9.

## Housekeeping note

The first commit of the workflow also contained `lxml-621-wheels/out/*`, files from another folder of this repo that were sitting in the shared working copy. They were not modified by this work.
