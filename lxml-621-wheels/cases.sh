#!/usr/bin/env bash
# usage: JOB=<label> bash cases.sh basic|fixes|transitive
# Every case runs in a fresh venv; full log goes to out/<JOB>-<case>.txt, one row to out/results-<JOB>.md
set -u
GROUP=$1
OUT=${OUT:-out}; mkdir -p "$OUT"
if [ "$RUNNER_OS" = Windows ]; then VBIN=Scripts; else VBIN=bin; fi
IMPORT='import lxml.etree as e; print(e.LXML_VERSION, e.LIBXML_VERSION)'
RES="$OUT/results-$JOB.md"
echo "| case | command | pip exit | import: LXML_VERSION LIBXML_VERSION |" > "$RES"
echo "|---|---|---|---|" >> "$RES"

runcase() { # name, command (run with the venv active), optional import snippet
  local name=$1 cmd=$2 imp=${3:-$IMPORT}
  local log="$OUT/$JOB-$name.txt"
  rm -rf "venv-$name"; python -m venv "venv-$name"
  . "venv-$name/$VBIN/activate"
  {
    echo "# case: $JOB / $name"
    echo "# utc: $(date -u +%FT%TZ)"
    echo "# runner: $RUNNER_OS $RUNNER_ARCH ImageOS=${ImageOS:-} ImageVersion=${ImageVersion:-}"
    python --version; python -c "import sys,platform; print(sys.executable, platform.platform())"
    pip --version
    echo "\$ $cmd"
  } > "$log" 2>&1
  eval "$cmd" >> "$log" 2>&1; local rc=$?
  echo "# exit code: $rc" >> "$log"
  local got; got=$(python -c "$imp" 2>&1 | tail -1)
  echo "# import check: $got" >> "$log"
  echo "| $name | \`$cmd\` | $rc | $got |" >> "$RES"
  echo "::group::$JOB / $name (exit $rc; import: $got)"; cat "$log"; echo "::endgroup::"
  deactivate
}

case "$GROUP" in
basic)
  runcase pip-install-lxml "pip install lxml"
  runcase pip-install-lxml-verbose "pip install -v lxml 2>&1 | tail -n 80" ;;
fixes)
  runcase a-pin-6.2.0 'pip install "lxml==6.2.0"'
  runcase b-only-binary 'pip install --only-binary=lxml lxml'
  runcase c-lt-6.2.1 'pip install "lxml<6.2.1"'
  runcase d1-uv 'uv pip install lxml'
  runcase d2-uv-only-binary 'uv pip install --only-binary lxml lxml'
  if [ "$RUNNER_OS" = Windows ]; then
    runcase f-no-binary-static-deps 'export STATIC_DEPS=true; timeout 900 pip install --no-binary lxml lxml'
    { echo "# f: toolchain present on runner?"; where cl 2>&1 | head -3; ls "/c/Program Files/Microsoft Visual Studio" 2>&1 | head; ls /c/vcpkg 2>&1 | head -3; } > "$OUT/$JOB-f-toolchain.txt" 2>&1
  else
    sudo apt-get install -y libxml2-dev libxslt1-dev > "$OUT/$JOB-e-apt.txt" 2>&1; echo "apt exit $?" >> "$OUT/$JOB-e-apt.txt"
    runcase e-apt-dev-then-pip 'pip install lxml'
  fi ;;
transitive)
  D=$(dirname "$0")
  DI='import docx, lxml.etree as e; print(e.LXML_VERSION, e.LIBXML_VERSION, "python-docx", docx.__version__ if hasattr(docx,"__version__") else "ok")'
  runcase t0-requirements "pip install -r $D/requirements.txt" "$DI"
  runcase t1-constraint-lt-6.2.1 "pip install -r $D/requirements.txt -c $D/constraints.txt" "$DI"
  runcase t2-only-binary "pip install --only-binary=lxml -r $D/requirements.txt" "$DI"
  runcase t3-pin-6.2.0-plus-reqs "pip install lxml==6.2.0 -r $D/requirements.txt" "$DI"
  runcase t4-uv-only-binary "uv pip install --only-binary lxml -r $D/requirements.txt" "$DI"
  runcase t5-env-PIP_ONLY_BINARY "PIP_ONLY_BINARY=lxml pip install -r $D/requirements.txt" "$DI"
  if [ "$RUNNER_OS" = Linux ]; then
    sudo apt-get install -y libxml2-dev libxslt1-dev > "$OUT/$JOB-t6-apt.txt" 2>&1
    runcase t6-apt-dev-then-requirements "pip install -r $D/requirements.txt" "$DI"
  fi ;;
esac
cat "$RES" >> "$GITHUB_STEP_SUMMARY"
