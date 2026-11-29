# Codex cybersecurity notice: which wording means which trigger

For the post [Codex "extra care" cybersecurity block: what set it off](https://nilaykabariya.blog/agents/codex-extra-care-for-cybersecurity).

The workflow `.github/workflows/codex-cyber-notice.yml` checks out openai/codex at a pinned commit and, on
`ubuntu-latest` with the repo's own Rust toolchain (1.99.1):

1. prints the source facts the post's tables come from: the version gate in `tui/src/app/safety_recourse.rs`
   (details are kept only for app servers 0.151.0 or newer) and, from `tui/src/chatwidget/safety_recourse/metadata.rs`,
   the lead phrase for each trigger source and the five cyber topics;
2. runs Codex's own TUI tests whose names contain `safety` (`cargo test -p codex-tui safety`) and prints the rendered
   notice snapshot.

**No OpenAI account or key.** The tests feed the TUI made-up server events; nothing reaches OpenAI. What the real
server flags, and how the closed-source Codex desktop app shows the notice, are not tested here.

Output: run [46270446507](https://github.com/nils44344/nk-repro/actions/runs/46270446507), November 29, 2026
(commit `8b2a4a4`): 27 passed, 1 failed (`agents_overview_acknowledges_inactive_steer_before_interrupt`, a check that the
message box is empty after a steer and interrupt through the agents overview, not the notice). `safety_recourse_handles_a_policy_block` passed.
Kept lines in `out/run-46270446507.txt`.

The first run, [46268951157](https://github.com/nils44344/nk-repro/actions/runs/46268951157), crashed with
`fatal runtime error: stack overflow` after two tests; the workflow now sets `RUST_MIN_STACK` to 32 MB.

The three files the post reads (`metadata.rs`, `history_cell/notices.rs`, `app/safety_recourse.rs`) are identical in
the `rust-v0.172.0` tag and at `8b2a4a4`.
