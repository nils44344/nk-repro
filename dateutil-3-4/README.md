# python-dateutil 3.0.0 / 4.0.0: botocore's `<3.0.0` cap, pandas dateutil timezones, and the missing `six`

Repro for a tested blog post. Workflow: `.github/workflows/dateutil-3-4.yml` (workflow_dispatch), script `cases.sh`,
runtime checks `check_boto.py`, `check_pandas.py`, `check_six.py`.
Run id: **46355760119** (https://github.com/nils44344/nk-repro/actions/runs/46355760119), commit 6552f1b, started
2026-11-30 04:50:22 UTC, finished 05:04:08 UTC, conclusion success (the job is green by design; the results are in the
logs). Logs of every case: `out/<group>-<runner>-<python>-<case>.txt`; per-job tables: `out/results-*.md`.

Every case runs in its own fresh venv. After the install command each log shows the exit code, `pip list`,
`pip check`, then the runtime check script and its output. A case "works" only when the install exit is 0 AND the
runtime check prints its success line.

## Environment (from the logs)
- ubuntu-latest = ImageOS ubuntu26, ImageVersion 20261122.9.1 (glibc 2.43); windows-latest = win25-vs2026 20261123.321.1
  (Windows Server 2025 10.0.26100).
- Python 3.13.18 and 3.14.10 (actions/setup-python), pip 26.2.2 (bundled, not upgraded), uv 0.13.10.
- Jobs: boto on Ubuntu 3.13 + 3.14; pandas on Ubuntu 3.13 + 3.14 and Windows 3.14; six on Ubuntu 3.13 + 3.14.

## PyPI state
Read inside the run at 2026-11-30T04:50:27Z (`out/pypi-meta.txt`) and again from pypi.org/pypi/<pkg>/json on
2026-11-30 06:55 UTC (same values):
- python-dateutil 2.9.0.post0 (2024-03-01, requires `six >=1.5`); **3.0.0 (2026-10-21 23:41 UTC, requires `six>=1.6`,
  `tzdata`)**; **4.0.0 (2026-11-01 07:02 UTC, requires_python `>=3.11`, requires only `tzdata`: no six)**. Latest: 4.0.0.
- botocore 1.44.14 (2026-11-29, latest) requires `python-dateutil<3.0.0,>=2.1`. boto3 1.44.14 requires
  `botocore<1.45.0,>=1.44.14`.
- boto3 0.0.3 and botocore 0.76.0 (both 2014-11-26): PyPI lists no requirements for them (`requires_dist` empty).
- pandas 2.3.3 (2025-09-29), 3.0.6 (2026-09-17), 3.1.0 (2026-10-22), 3.1.1 (2026-11-04, latest). pandas 3.x requires
  tzdata only on win32/emscripten.
- kaggle 2.2.5 (2026-10-22, latest) requires `python-dateutil` and not `six`.
- The botocore "last 5 versions" lines in the workflow's PyPI step printed nothing (the step piped through `tee`, so
  it stayed green); the botocore cap above comes from the `info` line and the 06:55 UTC re-check.

## 1. boto3 / botocore (`results-boto-ubuntu-latest-3.13.md`, `-3.14.md`; same result on both Pythons)
| Case | Command | Install exit | Installed | Runtime check |
|---|---|---|---|---|
| a1 | `pip install "boto3==1.44.14" "python-dateutil>=4"` | 1, ResolutionImpossible | nothing | - |
| a2 | `pip install boto3 "python-dateutil>=4"` | 0 (after 3 to 8.5 min of backtracking) | **boto3 0.0.3, botocore 0.76.0**, six 1.7.3, dateutil 4.0.0 | FAIL `No module named 'six.moves'` |
| a3 | `pip install boto3 "python-dateutil>=3"` | 0 (1.5 to 2 min) | same as a2 | FAIL, same |
| a4 | `pip install -r` (`boto3`, `python-dateutil`, unpinned) | 0 | boto3 1.44.14, dateutil 2.9.0.post0 | OK |
| a5 | `pip install -r` (`boto3==1.44.14`, `python-dateutil==4.0.0`) | 1, ResolutionImpossible | nothing | - |
| a6 | `pip install boto3`, then `pip install -U python-dateutil` | 0, but prints `ERROR: pip's dependency resolver ...`; `pip check` exit 1 | dateutil 4.0.0 under botocore 1.44.14 | OK (our three calls) |
| a7 | `uv pip install boto3 "python-dateutil>=4"` | 0 (resolved in 14-16 s) | boto3 0.0.3, botocore 0.76.0 | FAIL `No module named 'six.moves'` |
| a8 | `uv pip install -r` (unpinned) | 0 | boto3 1.44.14, dateutil 2.9.0.post0 | OK |
| a9 | `uv pip install -r` (both pinned) | 1, `No solution found when resolving dependencies` | nothing | - |
| f1 | `pip install boto3 "python-dateutil<3"` | 0 | boto3 1.44.14, dateutil 2.9.0.post0; pip check clean | OK |
| f2 | `pip install -r req -c constraints-lt3.txt` (`python-dateutil<3`) | 0 | same as f1 | OK |
| f3 | `pip install boto3`, then `pip install -U python-dateutil -c constraints-lt3.txt` | 0 | stays 2.9.0.post0 | OK |
| f4 | `pip install -U boto3 botocore "python-dateutil>=4"` | 0 | **boto3 0.0.3, botocore 0.76.0** | FAIL `No module named 'six.moves'` (does NOT help) |
| f5 | `uv pip install boto3 --override override-ge4.txt` (`python-dateutil>=4`) | 0 | boto3/botocore 1.44.14, dateutil 4.0.0, no six; `pip check` exit 1 | OK (our three calls) |

`check_boto.py` = import boto3 and botocore.utils, `botocore.utils.parse_timestamp()` on an ISO string and on an epoch
number, and `boto3.client("s3", region_name="us-east-1")`. No AWS request is made. "OK" in a6/f5 means only these
calls worked with dateutil 4.0.0; it is not a full botocore test, and botocore still declares `<3.0.0`.
(The epoch constant in the script is 2025-11-30; the printed datetime is correct for it.)

Verbatim, a1 (`out/boto-ubuntu-latest-3.13-a1-pinned-latest.txt`; 3.14 identical apart from the header):
```
ERROR: Cannot install boto3 and python-dateutil>=4 because these package versions have conflicting dependencies.

The conflict is caused by:
    The user requested python-dateutil>=4
    botocore 1.44.14 depends on python-dateutil<3.0.0 and >=2.1

Additionally, some packages in these conflicts have no matching distributions available for your environment:
    python-dateutil

To fix this you could try to:
1. loosen the range of package versions you've specified
2. remove package versions to allow pip to attempt to solve the dependency conflict

ERROR: ResolutionImpossible: for help visit https://pip.pypa.io/en/latest/topics/dependency-resolution/#dealing-with-dependency-conflicts
```
a9 (uv):
```
error: No solution found when resolving dependencies
  cause: Because botocore>=1.44.14 depends on python-dateutil>=2.1,<3.0.0 and boto3>=1.44.14 depends on botocore>=1.44.14, we can conclude that boto3>=1.44.14 depends on python-dateutil>=2.1,<3.0.0.
         And because you require boto3==1.44.14 and python-dateutil==4.0.0, we can conclude that your requirements are unsatisfiable.
```
a2 / a3 / f4 end of install and check:
```
Successfully installed bcdoc-0.12.2 boto3-0.0.3 botocore-0.76.0 docutils-0.23 jmespath-0.5.0 python-dateutil-4.0.0 six-1.7.3 tzdata-2026.6
...
  File ".../site-packages/botocore/config.py", line 18, in <module>
    from six.moves import configparser
ModuleNotFoundError: No module named 'six.moves'
```
`pip check` says `No broken requirements found.` in a2/a3/f4: nothing in the metadata flags the 2014 versions.
a6, verbatim:
```
ERROR: pip's dependency resolver does not currently take into account all the packages that are installed. This behaviour is the source of the following dependency conflicts.
botocore 1.44.14 requires python-dateutil<3.0.0,>=2.1, but you have python-dateutil 4.0.0 which is incompatible.
Successfully installed python-dateutil-4.0.0 tzdata-2026.6
```

## 2. pandas dateutil timezones (`results-pandas-*.md`)
`check_pandas.py` runs four calls: `Timestamp.tz_localize('dateutil/US/Pacific')`,
`date_range(..., tz=dateutil.tz.gettz('Europe/London'))`, `to_datetime(...).dt.tz_convert('dateutil/Asia/Kolkata')`,
and a control without dateutil, `Timestamp.tz_localize('US/Pacific')` (zoneinfo).

| Case | Command | Installed | Ubuntu 3.13 | Ubuntu 3.14 | Windows 3.14 |
|---|---|---|---|---|---|
| p1 | `pip install "pandas==3.1.0" "python-dateutil==3.0.0"` | 3.1.0 + 3.0.0 | 3 dateutil calls FAIL | same | same |
| p2 | `pip install "pandas==3.1.0" "python-dateutil==4.0.0"` | 3.1.0 + 4.0.0 | 3 FAIL | same | same |
| p3 | `pip install -r` (`pandas==3.1.0`) | dateutil 4.0.0 | 3 FAIL | same | same |
| p4 | `pip install "pandas==3.0.6"` | dateutil 4.0.0 | 3 FAIL | same | same |
| p5 | `pip install "pandas==2.3.3"` | dateutil 4.0.0 | tz_localize + date_range FAIL; tz_convert returned a naive `2024-01-01 00:00:00` after an "Exception ignored" traceback | same | same |
| p6 | `uv pip install "pandas==3.1.0"` | dateutil 4.0.0 | 3 FAIL | same | same |
| f1 | `pip install "pandas==3.1.1"` | 3.1.1 + 4.0.0 | all OK | all OK | all OK |
| f2 | `pip install "pandas==3.1.1" "python-dateutil==3.0.0"` | 3.1.1 + 3.0.0 | all OK | all OK | all OK |
| f3 | `pip install "pandas==3.1.0" "python-dateutil<3"` | 3.1.0 + 2.9.0.post0, **no tzdata** | dateutil calls OK; **control FAILS** `ZoneInfoNotFoundError: 'No time zone found with key US/Pacific'` | same | all OK (tzdata is a pandas dep on win32) |
| f4 | `pip install "pandas==2.3.3" "python-dateutil<3"` | 2.3.3 + 2.9.0.post0 + tzdata | all OK | all OK | all OK |
| f5 | `pip install -r req -c constraints-lt3.txt` (pandas 3.1.0) | as f3 | as f3 | as f3 | all OK |

Every failing dateutil call ends in (verbatim, p1 Ubuntu 3.13):
```
  File "pandas/_libs/tslibs/timestamps.pyx", line 3673, in pandas._libs.tslibs.timestamps.Timestamp.tz_localize
  File "pandas/_libs/tslibs/tzconversion.pyx", line 234, in pandas._libs.tslibs.tzconversion.tz_localize_to_utc_single
  File "pandas/_libs/tslibs/timezones.pyx", line 540, in pandas._libs.tslibs.timezones.get_dst_info
AttributeError: 'NoneType' object has no attribute 'total_seconds'
```
pandas 2.3.3 shows it at `timezones.pyx", line 356`. The f3/f5 control failure on Ubuntu is a side effect of pinning
dateutil below 3 on pandas 3.x: dateutil 3+/4 pulled in `tzdata`, 2.9.0.post0 does not, and the ubuntu26 runner image's
system zone files had no `US/Pacific` key. Not tested: pandas 3.1.0 + `python-dateutil<3` + `tzdata` installed by hand.

## 3. `No module named 'six'` (`results-six-*.md`; same on 3.13 and 3.14)
| Case | Command | Installed | `kaggle --version` |
|---|---|---|---|
| s1 | `pip install kaggle` | kaggle 2.2.5, dateutil 4.0.0, no six | FAIL `ModuleNotFoundError: No module named 'six'` |
| s2 | `uv pip install kaggle` | same | FAIL, same |
| s3 | `pip install kaggle "python-dateutil==3.0.0"` | six 1.17.0 comes with dateutil 3.0.0 | OK `Kaggle CLI 2.2.5` |
| f1 | `pip install kaggle six` | six 1.17.0 | OK |
| f2 | `pip install kaggle "python-dateutil<4"` | dateutil 3.0.0 + six | OK |
| f3 | `pip install kaggle 'python-dateutil<3'`, then `pip install -U python-dateutil` | dateutil 4.0.0, six 1.17.0 left behind | OK (an upgraded env keeps six; only fresh installs lose it) |
| f4 | `pip install "kaggle @ git+https://github.com/Kaggle/kaggle-cli.git"` (commit 09aeefa111fa702b91f923b7858289c7f1e47b7b) | kaggle 2.2.5 from main, no six | OK; no `import six` left in the package |

`check_six.py` scans the installed kaggle package: 2.2.5 does not declare six and has `import six` at
`kaggle/models/upload_file.py:22`. Verbatim, s1:
```
  File ".../site-packages/kaggle/models/upload_file.py", line 22, in <module>
    import six
ModuleNotFoundError: No module named 'six'
```
Kaggle/kaggle-cli#1239 ("fix: stop importing the undeclared six package in UploadFile") was merged 2026-11-03; PyPI's
latest kaggle is still 2.2.5 (2026-10-22) at the time of the run.

## Not tested
macOS; Python 3.11/3.12; conda; Poetry/pipenv; Dependabot itself (a5/a9 only reproduce a requirements file with both
pins); real AWS calls; other packages that import six without declaring it (only kaggle was run); pandas 3.1.0 with
dateutil<3 plus tzdata.

## Post
Draft on nilaykabariya.blog (not yet published): /fixes/botocore-depends-on-python-dateutil-3-0-0-conflict
