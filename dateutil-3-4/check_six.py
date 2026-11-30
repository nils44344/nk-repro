# Runtime check after a kaggle install: versions, which kaggle files import six, then run the CLI.
import importlib.metadata as md, pathlib, subprocess, sys, shutil
for p in ("kaggle", "python-dateutil", "six"):
    try: print(f"{p}=={md.version(p)}")
    except md.PackageNotFoundError: print(f"{p}: not installed")
try:
    req = md.requires("kaggle") or []
    print("kaggle declares six:", any(r.split(";")[0].strip().lower().startswith("six") for r in req))
    root = pathlib.Path(md.distribution("kaggle").locate_file("kaggle"))
    for f in sorted(root.rglob("*.py")):
        for i, line in enumerate(f.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if line.strip().startswith(("import six", "from six")):
                print(f"  six import: kaggle/{f.relative_to(root).as_posix()}:{i}: {line.strip()}")
except Exception as e:
    print("scan failed:", e)
exe = shutil.which("kaggle")
r = subprocess.run([exe, "--version"], capture_output=True, text=True)
print("$ kaggle --version  (exit", r.returncode, ")"); print(r.stdout + r.stderr)
last = (r.stdout + r.stderr).strip().splitlines()[-1:] or ["(no output)"]
print("RESULT:", "ModuleNotFoundError six" if "No module named 'six'" in r.stderr else f"exit {r.returncode}: {last[0][:150]}")
