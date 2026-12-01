# openssl4-tlsv1

`AttributeError: module 'ssl' has no attribute 'PROTOCOL_TLSv1'. Did you mean: 'PROTOCOL_TLS'?` and the elastic-transport `ValueError: Unsupported value for 'ssl_version'` on a Python linked against OpenSSL 4.

Run: [46575179419](https://github.com/nils44344/nk-repro/actions/runs/46575179419) (December 1, 2026, UTC), `macos-latest` (macOS 26.7.2, arm64, image 20261123.0526.1). Log: [out/run-46575179419.txt](out/run-46575179419.txt).

Each Python gets a fresh venv and the same calls ([cases.sh](cases.sh), [node.py](node.py)).

| Python | `ssl.OPENSSL_VERSION` | `ssl.PROTOCOL_TLSv1` | mysql-connector-python 26.7.0 / 26.10.0 import | elastic-transport 9.4.2 / 8.19.0 | elastic-transport 9.4.3 / 8.19.1 |
|---|---|---|---|---|---|
| Homebrew python@3.14 3.14.10 (depends on openssl@4 4.1.0) | OpenSSL 4.1.0 | AttributeError | AttributeError (network.py line 46) | ValueError at node construction | ok |
| Homebrew python@3.13 3.13.18 (openssl@3 3.5.9) | OpenSSL 3.5.9 | ok | ok | ok | ok |
| actions/setup-python 3.14.10 | OpenSSL 3.5.9 | ok | ok | ok | ok |
| uv-managed 3.14.10 | OpenSSL 3.5.9 | ok | ok | ok | ok |

On the OpenSSL 4 Python, `dir(ssl)` has only `PROTOCOL_SSLv23`, `PROTOCOL_TLS`, `PROTOCOL_TLS_CLIENT`, `PROTOCOL_TLS_SERVER`, and `HAS_TLSv1, HAS_TLSv1_1, HAS_TLSv1_2, HAS_TLSv1_3` print `False False False True`.

`elasticsearch==9.5.1` pulled elastic-transport 9.4.3 and built a client on every Python.

Post: https://nilaykabariya.blog/fixes/python-ssl-has-no-attribute-protocol-tlsv1-openssl-4
