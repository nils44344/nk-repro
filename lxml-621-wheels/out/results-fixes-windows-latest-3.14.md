| case | command | pip exit | import: LXML_VERSION LIBXML_VERSION |
|---|---|---|---|
| a-pin-6.2.0 | `pip install "lxml==6.2.0"` | 0 | (6, 2, 0, 0) (2, 11, 9) |
| b-only-binary | `pip install --only-binary=lxml lxml` | 0 | (6, 2, 0, 0) (2, 11, 9) |
| c-lt-6.2.1 | `pip install "lxml<6.2.1"` | 0 | (6, 2, 0, 0) (2, 11, 9) |
| d1-uv | `uv pip install lxml` | 1 | ModuleNotFoundError: No module named 'lxml' |
| d2-uv-only-binary | `uv pip install --only-binary lxml lxml` | 0 | (6, 2, 0, 0) (2, 11, 9) |
| f-no-binary-static-deps | `export STATIC_DEPS=true; timeout 900 pip install --no-binary lxml lxml` | 0 | (6, 2, 1, 0) (2, 11, 9) |
