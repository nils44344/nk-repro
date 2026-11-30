| case | command | pip exit | import: LXML_VERSION LIBXML_VERSION |
|---|---|---|---|
| a-pin-6.2.0 | `pip install "lxml==6.2.0"` | 0 | (6, 2, 0, 0) (2, 14, 6) |
| b-only-binary | `pip install --only-binary=lxml lxml` | 0 | (6, 2, 0, 0) (2, 14, 6) |
| c-lt-6.2.1 | `pip install "lxml<6.2.1"` | 0 | (6, 2, 0, 0) (2, 14, 6) |
| d1-uv | `uv pip install lxml` | 1 | ModuleNotFoundError: No module named 'lxml'. Did you mean: 'xml'? |
| d2-uv-only-binary | `uv pip install --only-binary lxml lxml` | 0 | (6, 2, 0, 0) (2, 14, 6) |
| e-apt-dev-then-pip | `pip install lxml` | 0 | (6, 2, 1, 0) (2, 15, 2) |
