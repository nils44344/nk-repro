# Codex CLI "Selected model is at capacity. Please try a different model."

What codex-cli 0.175.0 does when the Responses API is overloaded, measured against a local stand-in server
(`mock.py`) instead of OpenAI, so each server answer can be chosen. Run on GitHub Actions, December 9, 2026.

| Server answer | Retry settings | Requests | Time to error | Printed before the error |
|---|---|---|---|---|
| 503 `server_is_overloaded`, no Retry-After | defaults (4 / 5) | 5 | 3 s | nothing |
| 503 `server_is_overloaded`, Retry-After: 5 | defaults | 30 | 146 s | `Reconnecting... 1/5` .. `5/5` |
| 503 `server_is_overloaded`, Retry-After: 30 | request 0, stream 2 | 3 | 60 s | `Reconnecting... 1/2`, `2/2` |
| 503 `server_is_overloaded`, Retry-After: 5 | request 0, stream 0 | 1 | < 1 s | nothing |
| 503 with no error code | defaults | 30 | 25 s | ends with `unexpected status 503 Service Unavailable` instead |
| model A overloaded, `-m` model B | request 0, stream 0 | 1 | < 1 s | the answer, exit 0 |

- The retry counts are provider settings (`request_max_retries`, `stream_max_retries`). For the built-in `openai`
  provider they can't be set: `[model_providers.openai]` with them fails with "Built-in providers cannot be
  overridden"; at the top of config.toml they are reported as ignored (`reserved.sh`).
- With nothing listening on the address, 0.175.0 prints `ERROR: Reconnecting... waiting for network` until stopped.

Runs: [six cases](https://github.com/nils44344/nk-repro/actions/runs/48255419924),
[config placements](https://github.com/nils44344/nk-repro/actions/runs/48246377331),
[no server](https://github.com/nils44344/nk-repro/actions/runs/48246127410).

Write-up: https://nilaykabariya.blog/agents/codex-selected-model-is-at-capacity
