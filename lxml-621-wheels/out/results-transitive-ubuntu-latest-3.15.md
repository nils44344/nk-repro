| case | command | pip exit | import: LXML_VERSION LIBXML_VERSION |
|---|---|---|---|
| t0-requirements | `pip install -r lxml-621-wheels/requirements.txt` | 1 | ModuleNotFoundError: No module named 'docx' |
| t1-constraint-lt-6.2.1 | `pip install -r lxml-621-wheels/requirements.txt -c lxml-621-wheels/constraints.txt` | 0 | (6, 2, 0, 0) (2, 14, 6) python-docx 1.2.0 |
| t2-only-binary | `pip install --only-binary=lxml -r lxml-621-wheels/requirements.txt` | 0 | (6, 2, 0, 0) (2, 14, 6) python-docx 1.2.0 |
| t3-pin-6.2.0-plus-reqs | `pip install lxml==6.2.0 -r lxml-621-wheels/requirements.txt` | 0 | (6, 2, 0, 0) (2, 14, 6) python-docx 1.2.0 |
| t4-uv-only-binary | `uv pip install --only-binary lxml -r lxml-621-wheels/requirements.txt` | 0 | (6, 2, 0, 0) (2, 14, 6) python-docx 1.2.0 |
| t5-env-PIP_ONLY_BINARY | `PIP_ONLY_BINARY=lxml pip install -r lxml-621-wheels/requirements.txt` | 0 | (6, 2, 0, 0) (2, 14, 6) python-docx 1.2.0 |
| t6-apt-dev-then-requirements | `pip install -r lxml-621-wheels/requirements.txt` | 0 | (6, 2, 1, 0) (2, 15, 2) python-docx 1.2.0 |
