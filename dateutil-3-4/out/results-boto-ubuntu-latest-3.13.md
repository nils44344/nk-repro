| case | command | install exit | runtime check |
|---|---|---|---|
| a1-pinned-latest | `pip install "boto3==1.44.14" "python-dateutil>=4"` | 1 | (no RESULT) ModuleNotFoundError: No module named 'boto3' |
| a2-unpinned-boto3-ge4 | `timeout 900 pip install boto3 "python-dateutil>=4"` | 0 | (no RESULT) ModuleNotFoundError: No module named 'six.moves' |
| a3-unpinned-boto3-ge3 | `timeout 900 pip install boto3 "python-dateutil>=3"` | 0 | (no RESULT) ModuleNotFoundError: No module named 'six.moves' |
| a4-req-unpinned | `pip install -r dateutil-3-4/req-boto-unpinned.txt` | 0 | RESULT: boto3 imports and works |
| a5-req-dependabot-pins | `pip install -r dateutil-3-4/req-boto-dependabot.txt` | 1 | (no RESULT) ModuleNotFoundError: No module named 'boto3' |
| a6-upgrade-dateutil-in-boto-env | `pip install boto3 && echo '$ pip install -U python-dateutil' && pip install -U python-dateutil` | 0 | RESULT: boto3 imports and works |
| a7-uv-ge4 | `uv pip install boto3 "python-dateutil>=4"` | 0 | (no RESULT) ModuleNotFoundError: No module named 'six.moves' |
| a8-uv-req-unpinned | `uv pip install -r dateutil-3-4/req-boto-unpinned.txt` | 0 | RESULT: boto3 imports and works |
| a9-uv-dependabot-pins | `uv pip install -r dateutil-3-4/req-boto-dependabot.txt` | 1 | (no RESULT) ModuleNotFoundError: No module named 'boto3' |
| f1-pin-lt3 | `pip install boto3 "python-dateutil<3"` | 0 | RESULT: boto3 imports and works |
| f2-constraints-lt3 | `pip install -r dateutil-3-4/req-boto-unpinned.txt -c dateutil-3-4/constraints-lt3.txt` | 0 | RESULT: boto3 imports and works |
| f3-upgrade-with-constraints | `pip install boto3 && echo '$ pip install -U python-dateutil -c dateutil-3-4/constraints-lt3.txt' && pip install -U python-dateutil -c dateutil-3-4/constraints-lt3.txt` | 0 | RESULT: boto3 imports and works |
| f4-upgrade-boto3-botocore | `pip install -U boto3 botocore "python-dateutil>=4"` | 0 | (no RESULT) ModuleNotFoundError: No module named 'six.moves' |
| f5-uv-override-ge4 | `uv pip install boto3 --override dateutil-3-4/override-ge4.txt` | 0 | RESULT: boto3 imports and works |
