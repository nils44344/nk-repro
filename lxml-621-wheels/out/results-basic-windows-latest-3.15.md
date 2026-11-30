| case | command | pip exit | import: LXML_VERSION LIBXML_VERSION |
|---|---|---|---|
| pip-install-lxml | `pip install lxml` | 1 | ModuleNotFoundError: No module named 'lxml'. Did you mean: 'xml'? |
| pip-install-lxml-verbose | `pip install -v lxml 2>&1 | tail -n 80` | 0 | ModuleNotFoundError: No module named 'lxml'. Did you mean: 'xml'? |
