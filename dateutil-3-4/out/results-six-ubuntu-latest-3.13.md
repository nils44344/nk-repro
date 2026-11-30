| case | command | install exit | runtime check |
|---|---|---|---|
| s1-pip-kaggle | `pip install kaggle` | 0 | RESULT: ModuleNotFoundError six |
| s2-uv-kaggle | `uv pip install kaggle` | 0 | RESULT: ModuleNotFoundError six |
| s3-kaggle-dateutil300 | `pip install kaggle "python-dateutil==3.0.0"` | 0 | RESULT: exit 0: Kaggle CLI 2.2.5 |
| f1-plus-six | `pip install kaggle six` | 0 | RESULT: exit 0: Kaggle CLI 2.2.5 |
| f2-dateutil-lt4 | `pip install kaggle "python-dateutil<4"` | 0 | RESULT: exit 0: Kaggle CLI 2.2.5 |
| f3-upgrade-path-keeps-six | `pip install kaggle 'python-dateutil<3' && echo '$ pip install -U python-dateutil' && pip install -U python-dateutil` | 0 | RESULT: exit 0: Kaggle CLI 2.2.5 |
| f4-kaggle-git-main | `pip install "kaggle @ git+https://github.com/Kaggle/kaggle-cli.git"` | 0 | RESULT: exit 0: Kaggle CLI 2.2.5 |
