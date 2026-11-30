# lxml 6.2.1 has no cp314 Windows wheel and no cp315 wheel: `pip install lxml` falls back to the sdist and fails

Repro for a tested blog post. Workflow: `.github/workflows/lxml-621-wheels.yml` (workflow_dispatch), script `cases.sh`.
Run id: **46345594693** (https://github.com/nils44344/nk-repro/actions/runs/46345594693), started 2026-11-30 03:12 UTC.
Logs of every case: `out/*.txt`; per-job result tables: `out/results-*.md`.

## Environment (from the logs)
- pip 26.2.2 everywhere (the version bundled with the setup-python venvs; no pip upgrade).
- Python: Windows 3.14.10, 3.13.17, 3.15.2; Linux 3.15.2 and 3.14.10; macOS 3.15.2 (all via actions/setup-python, allow-prereleases on).
- Runner images: windows-latest = win25-vs2026 20261123.321.1 (Windows Server 2025 10.0.26100, MSVC 14.52.37025 / VS 18 present); ubuntu-latest = ubuntu26 20261122.9.1 (glibc 2.43); macos-latest = macos26 20261123.0526.1 (macOS 26.7.2 arm64).

## PyPI state at test time
Checked 2026-11-30T03:11:19Z locally and again 2026-11-30T03:12:35Z inside the run (`out/pypi-files.txt`, `out/pypi-time.txt`). Latest stable still 6.2.1; **no new uploads since 29 Nov**.
- **6.2.1**: uploaded 2026-11-29 18:01:35 to 18:07:40 UTC, 106 files (sdist + 105 wheels). cp314 files, exactly 9: macosx_10_15_universal2, macosx_10_15_x86_64, manylinux2014_aarch64, manylinux2014_x86_64, manylinux_2_26_aarch64, manylinux_2_26_ppc64le, manylinux_2_26_x86_64, manylinux_2_28_i686, manylinux_2_31_armv7l. **cp314 Windows: none. cp315: none at all. No cp314t either.** No musllinux cp314 either.
- **6.2.0**: 2026-11-27 15:02-15:07 UTC, 164 files. cp314: 18 non-t (incl. win32, win_amd64, win_arm64, 4 musllinux) plus cp314t equivalents; cp315 and cp315t on Linux (manylinux, musllinux), macOS and Windows (win32/win_amd64/win_arm64).
- 7.0.0a1-a3 and 7.0.0b1 (2026-08-22) exist and have cp314 Windows wheels, but pip ignores pre-releases by default.

## Case table (run 46345594693)
| Case | pip result | Version / libxml2 |
|---|---|---|
| windows-latest, Py 3.14.10, `pip install lxml` | **FAIL**: downloads lxml-6.2.1.tar.gz, C1083, "Failed building wheel for lxml" | none |
| windows-latest, Py 3.13.17 (control) | OK, `lxml-6.2.1-cp313-cp313-win_amd64.whl` | 6.2.1 / 2.11.9 |
| windows-latest, Py 3.15.2 | **FAIL**, same C1083 | none |
| ubuntu-latest, Py 3.15.2 | **FAIL** at "Getting requirements to build wheel": "Please make sure the libxml2 and libxslt development packages are installed." | none |
| ubuntu-latest, Py 3.14.10 (control) | OK, `lxml-6.2.1-cp314-cp314-manylinux_2_26_x86_64...whl` | 6.2.1 / 2.14.6 |
| macos-latest, Py 3.15.2 | OK but **built from source** (sdist; created cp315 universal2 wheel, ~1-2 min, "still running...") | 6.2.1 / 2.9.13 (macOS system libxml2) |

## Verbatim errors
### Windows, Python 3.14 (`out/basic-windows-latest-3.14-pip-install-lxml.txt`; 3.15 is identical apart from paths)
```
# case: basic-windows-latest-3.14 / pip-install-lxml
# utc: 2026-11-30T03:12:45Z
# runner: Windows X64 ImageOS=win25-vs2026 ImageVersion=20261123.321.1
Python 3.14.10
D:\a\nk-repro\nk-repro\venv-pip-install-lxml\Scripts\python.exe Windows-2025Server-10.0.26100-SP0
pip 26.2.2 from D:\a\nk-repro\nk-repro\venv-pip-install-lxml\Lib\site-packages\pip (python 3.14)
$ pip install lxml
Collecting lxml
Building wheels for collected packages: lxml
  Building wheel for lxml (pyproject.toml): started
  Building wheel for lxml (pyproject.toml): finished with status 'error'
  error: subprocess-exited-with-error
  
  × Building wheel for lxml (pyproject.toml) did not run successfully.
  │ exit code: 1
  ╰─> [112 lines of output]
      Building lxml version 6.2.1.
      Building without Cython.
      Building against pre-built libxml2 andl libxslt libraries
      [... 95 lines of copying/creating build\... elided; see out/ for full log ...]
      building 'lxml.etree' extension [cl.exe command line cut]
      C:\Users\runneradmin\AppData\Local\Temp\pip-install-oac6fd5w\lxml_66f083af58da4a29bebefd77d09c2378\src\lxml\includes/etree_defs.h(12): fatal error C1083: Cannot open include file: 'libxml/xmlver
      C:\Users\RUNNER~1\AppData\Local\Temp\xmlXPathInitm0zj1lqa.c(1): fatal error C1083: Cannot open include file: 'libxml/xpath.h': No such file or directory
      *********************************************************************************
      Could not find function xmlXPathInit in library libxml2. Is libxml2 installed?
      Is your C compiler installed and configured correctly?
      *********************************************************************************
      error: Command ['cl.exe ... /Tcsrc\lxml\etree.c ...'] returned non-zero exit status 2. [cut]
      [end of output]
  
  note: This error originates from a subprocess, and is likely not a problem with pip.
  ERROR: Failed building wheel for lxml
Failed to build lxml
error: failed-wheel-build-for-install

× Failed to build installable wheels for some pyproject.toml based projects
╰─> lxml
# exit code: 1
# import check: ModuleNotFoundError: No module named 'lxml'
```
Note: the first C1083 in the log is `libxml/xmlversion.h` (from `etree_defs.h(12)` while compiling etree.c); the `libxml/xpath.h` one is lxml's probe of `xmlXPathInit`. Both are the same cause: no libxml2 headers.

### Linux, Python 3.15 (`out/basic-ubuntu-latest-3.15-pip-install-lxml.txt`, from the Collecting line)
```
Collecting lxml
  Downloading lxml-6.2.1.tar.gz (4.5 MB)
     ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━ 4.5/4.5 MB 66.5 MB/s  0:00:00
  Installing build dependencies: started
  Installing build dependencies: finished with status 'done'
  Getting requirements to build wheel: started
  Getting requirements to build wheel: finished with status 'error'
  error: subprocess-exited-with-error
  
  × Getting requirements to build wheel did not run successfully.
  │ exit code: 1
  ╰─> [3 lines of output]
      Building lxml version 6.2.1.
      Building without Cython.
      Error: Please make sure the libxml2 and libxslt development packages are installed.
      [end of output]
  
  note: This error originates from a subprocess, and is likely not a problem with pip.
ERROR: Failed to build 'lxml' when getting requirements to build wheel
# exit code: 1
# import check: ModuleNotFoundError: No module named 'lxml'. Did you mean: 'xml'?
```
The same Linux error shows in uv: `error: Failed to build lxml==6.2.1 ... Error: Please make sure the libxml2 and libxslt development packages are installed.`

## Fixes (Windows 3.14 = run job "fixes (windows-latest, 3.14)", Linux 3.15 = "fixes (ubuntu-latest, 3.15)")
Each case in a fresh venv; import check: `python -c "import lxml.etree as e; print(e.LXML_VERSION, e.LIBXML_VERSION)"`.
| Fix | Windows 3.14 | Linux 3.15 |
|---|---|---|
| a. `pip install "lxml==6.2.0"` | OK, (6,2,0,0) / 2.11.9, imports | OK, (6,2,0,0) / 2.14.6, imports |
| b. `pip install --only-binary=lxml lxml` | OK: **pip falls back to 6.2.0** (`lxml-6.2.0-cp314-cp314-win_amd64.whl`) | OK: falls back to 6.2.0 (`cp315-...manylinux_2_26_x86_64` wheel) |
| c. `pip install "lxml<6.2.1"` | OK, 6.2.0 / 2.11.9 | OK, 6.2.0 / 2.14.6 |
| d1. `uv pip install lxml` | **FAIL**: uv picks 6.2.1 sdist ("Building lxml==6.2.1", same C1083 / libxml2-dev error) | **FAIL** (libxml2 dev packages error) |
| d2. `uv pip install --only-binary lxml lxml` | OK: uv installs **6.2.0** | OK: 6.2.0 |
| e. Linux: `sudo apt-get install -y libxml2-dev libxslt1-dev` then `pip install lxml` | n/a | OK: builds **6.2.1** from source (~1-2 min), libxml2 2.15.2 (system), imports |
| f. Windows no-admin build route | **Contradiction with expectation: there is one.** `STATIC_DEPS=true pip install --no-binary lxml lxml` succeeded on the runner: built `lxml-6.2.1-cp314-cp314-win_amd64.whl` (4.1 MB), imports, 6.2.1 / libxml2 2.11.9. lxml's own static-deps build downloads prebuilt libxml2/libxslt binaries; needs MSVC (preinstalled on the runner, a plain user needs Build Tools) but no admin to supply libxml2. Not tested on a machine without MSVC. | n/a |

## Transitive: requirements.txt `lxml>=6` + `python-docx` (python-docx 1.2.0)
| Case | Windows 3.14 | Linux 3.15 |
|---|---|---|
| `pip install -r requirements.txt` | **FAIL** (lxml>=6 resolves to 6.2.1 sdist; same errors; docx not installed either) | **FAIL** |
| + `-c constraints.txt` (`lxml<6.2.1`) | OK, lxml 6.2.0 + python-docx import | OK, 6.2.0 |
| `--only-binary=lxml -r requirements.txt` | OK, 6.2.0 | OK, 6.2.0 |
| `lxml==6.2.0 -r requirements.txt` | OK, 6.2.0 | OK, 6.2.0 |
| `uv pip install --only-binary lxml -r requirements.txt` | OK, 6.2.0 | OK, 6.2.0 |
| env `PIP_ONLY_BINARY=lxml pip install -r requirements.txt` | OK, 6.2.0 | OK, 6.2.0 |
| apt libxml2-dev libxslt1-dev then `-r requirements.txt` | n/a | OK, builds 6.2.1 |

Notes: `pip-install-lxml-verbose` rows in out/results-basic-*.md show exit 0 because the pipeline exit is that of `tail`; ignore them (the log shows the same result). MSVC (cl.exe, VS 18 Enterprise) is present on the Windows runner and is what fails; it just has no libxml2 headers.
