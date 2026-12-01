# ansible-py315

`AttributeError: module 'dataclasses' has no attribute '_is_type'` from ansible-core 2.21 on Python 3.15.

Run: [46575769967](https://github.com/nils44344/nk-repro/actions/runs/46575769967) (December 1, 2026, UTC), `ubuntu-latest` (Ubuntu 26.04.1, image ubuntu26/20261122.9), `actions/setup-python` 3.15.2 and 3.14.10. Log: [out/run-46575769967.txt](out/run-46575769967.txt). Each case is a fresh venv ([cases.sh](cases.sh)) running `ansible --version`, a one-task localhost playbook ([play.yml](play.yml)) and, where installed, `ansible-lint --offline play.yml`.

| pip install | ansible-core | Python 3.15.2 | Python 3.14.10 |
|---|---|---|---|
| `ansible-core==2.21.7` | 2.21.7 | AttributeError `_is_type` | playbook ok |
| `ansible-core==2.22.1` | 2.22.1 | playbook ok | playbook ok |
| `ansible==14.*` (got 14.6.0) | 2.21.7 | AttributeError `_is_type` | playbook ok |
| `ansible==15.0.0` | 2.22.1 | playbook ok | playbook ok |
| `ansible-lint==26.11.1 ansible-core==2.21.7` | 2.21.7 | ansible-lint exit 3: `CRITICAL:root:module 'dataclasses' has no attribute '_is_type'` | lint runs (exit 2, same two findings) |
| `ansible-lint==26.11.1` | 2.22.1 | lint runs (exit 2 = two rule findings on play.yml) | lint runs (same) |

Job `uvtool`: Python 3.15 on PATH, `uv tool install --python 3.14 "ansible-core==2.21.7"` gave ansible [core 2.21.7] on Python 3.14.4 and the playbook ran.

Note: the `exit=` printed right after `ansible --version` is the exit of `tail`, not of ansible; use the playbook exit.

Post: https://nilaykabariya.blog/fixes/ansible-dataclasses-has-no-attribute-is-type-python-3-15
