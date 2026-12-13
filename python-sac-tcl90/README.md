# Which Python builds for Windows ship unsigned DLLs (Smart App Control and tkinter)

Context: python/cpython#163511. With Smart App Control on, Python 3.14.11 `import tkinter` fails with
"DLL load failed while importing _tkinter: An Application Control policy has blocked this file." because `tcl90.dll`
is not signed.

`check.ps1` installs one build on a fresh `windows-latest` runner and prints the Authenticode status, signer and
SHA-256 (first 16 hex) of every DLL in its `DLLs` folder, plus the Tcl/Tk patch level.
Workflow: `.github/workflows/python-sac-tcl90.yml` (manual dispatch). Run 49104916642, 2026-12-13:

| Build | Tcl/Tk | Tcl DLL | Hash | Unsigned DLLs |
|---|---|---|---|---|
| python.org 3.13.17 | 8.6.15 | tcl86t.dll Valid (PSF) | A308BEAE8555CFF5 | 0 of 7 |
| python.org 3.14.9 | 9.0.4 | tcl90.dll NotSigned | A1FB45F963B05CB0 | 4 of 8 |
| python.org 3.14.10 | 9.0.4 | tcl90.dll NotSigned | A1FB45F963B05CB0 | 4 of 8 |
| python.org 3.14.11 | 9.0.5 | tcl90.dll NotSigned | 84D22B1922B899B8 | 4 of 8 |
| python.org 3.15.3 | 9.0.5 | tcl90.dll NotSigned | 84D22B1922B899B8 | 4 of 8 |
| NuGet python 3.14.11 | no tkinter | - | - | 0 of 5 |
| uv-managed 3.14.11 | 9.0.4 | tcl90.dll NotSigned | A1FB45F963B05CB0 | 8 of 8 |

Unsigned in every 3.14/3.15 installer: tcl90.dll, tcl9tk90.dll, libtommath.dll, zlib1.dll.
Not run: a PC with Smart App Control on (signatures only).

Write-up: https://nilaykabariya.blog/fixes/python-tkinter-blocked-smart-app-control
