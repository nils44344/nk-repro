#!/usr/bin/env bash
# usage: JOB=<label> bash dateutil-3-4/cases.sh boto|pandas|six   (run from the repo root)
# Every case runs in a fresh venv; full log goes to out/<JOB>-<case>.txt, one row to out/results-<JOB>.md
set -u
GROUP=$1
D=dateutil-3-4
OUT=${OUT:-out}; mkdir -p "$OUT"
if [ "${RUNNER_OS:-}" = Windows ]; then VBIN=Scripts; else VBIN=bin; fi
RES="$OUT/results-$JOB.md"
echo "| case | command | install exit | runtime check |" > "$RES"
echo "|---|---|---|---|" >> "$RES"

runcase() { # name, command (venv active), check script
  local name=$1 cmd=$2 chk=$3
  local log="$OUT/$JOB-$name.txt"
  rm -rf "venv-$name"; python -m venv "venv-$name"
  . "venv-$name/$VBIN/activate"
  {
    echo "# case: $JOB / $name"
    echo "# utc: $(date -u +%FT%TZ)"
    echo "# runner: ${RUNNER_OS:-} ${RUNNER_ARCH:-} ImageOS=${ImageOS:-} ImageVersion=${ImageVersion:-}"
    python --version; python -c "import sys,platform; print(sys.executable, platform.platform())"
    pip --version; uv --version 2>/dev/null
    echo "\$ $cmd"
  } > "$log" 2>&1
  eval "$cmd" >> "$log" 2>&1; local rc=$?
  { echo "# exit code: $rc"
    echo "\$ pip list"; pip list 2>&1
    echo "\$ pip check"; pip check 2>&1; echo "# pip check exit: $?"
    echo "\$ python $D/$chk"; } >> "$log"
  python "$D/$chk" > "$OUT/.chk" 2>&1; echo "# check exit: $?" >> "$OUT/.chk"
  cat "$OUT/.chk" >> "$log"
  local got; got=$(grep '^RESULT' "$OUT/.chk" | tail -1)
  [ -z "$got" ] && got="(no RESULT) $(grep -v '^#' "$OUT/.chk" | tail -1)"
  echo "| $name | \`$cmd\` | $rc | ${got//|/\\|} |" >> "$RES"
  echo "::group::$JOB / $name (exit $rc; $got)"; cat "$log"; echo "::endgroup::"
  deactivate
}

UPG='pip install -U python-dateutil'
UPGC="pip install -U python-dateutil -c $D/constraints-lt3.txt"

case "$GROUP" in
boto)
  C=check_boto.py
  # error paths
  runcase a1-pinned-latest 'pip install "boto3==1.44.14" "python-dateutil>=4"' $C
  runcase a2-unpinned-boto3-ge4 'timeout 900 pip install boto3 "python-dateutil>=4"' $C
  runcase a3-unpinned-boto3-ge3 'timeout 900 pip install boto3 "python-dateutil>=3"' $C
  runcase a4-req-unpinned "pip install -r $D/req-boto-unpinned.txt" $C
  runcase a5-req-dependabot-pins "pip install -r $D/req-boto-dependabot.txt" $C
  runcase a6-upgrade-dateutil-in-boto-env "pip install boto3 && echo '\$ $UPG' && $UPG" $C
  runcase a7-uv-ge4 'uv pip install boto3 "python-dateutil>=4"' $C
  runcase a8-uv-req-unpinned "uv pip install -r $D/req-boto-unpinned.txt" $C
  runcase a9-uv-dependabot-pins "uv pip install -r $D/req-boto-dependabot.txt" $C
  # fixes
  runcase f1-pin-lt3 'pip install boto3 "python-dateutil<3"' $C
  runcase f2-constraints-lt3 "pip install -r $D/req-boto-unpinned.txt -c $D/constraints-lt3.txt" $C
  runcase f3-upgrade-with-constraints "pip install boto3 && echo '\$ $UPGC' && $UPGC" $C
  runcase f4-upgrade-boto3-botocore 'pip install -U boto3 botocore "python-dateutil>=4"' $C
  runcase f5-uv-override-ge4 "uv pip install boto3 --override $D/override-ge4.txt" $C ;;
pandas)
  C=check_pandas.py
  runcase p1-pandas310-dateutil300 'pip install "pandas==3.1.0" "python-dateutil==3.0.0"' $C
  runcase p2-pandas310-dateutil400 'pip install "pandas==3.1.0" "python-dateutil==4.0.0"' $C
  runcase p3-req-pandas310-only "pip install -r $D/req-pandas-310.txt" $C
  runcase p4-pandas306-unpinned 'pip install "pandas==3.0.6"' $C
  runcase p5-pandas233-unpinned 'pip install "pandas==2.3.3"' $C
  runcase p6-uv-pandas310 'uv pip install "pandas==3.1.0"' $C
  runcase f1-pandas311-latest 'pip install "pandas==3.1.1"' $C
  runcase f2-pandas311-dateutil300 'pip install "pandas==3.1.1" "python-dateutil==3.0.0"' $C
  runcase f3-pandas310-dateutil-lt3 'pip install "pandas==3.1.0" "python-dateutil<3"' $C
  runcase f4-pandas233-dateutil-lt3 'pip install "pandas==2.3.3" "python-dateutil<3"' $C
  runcase f5-pandas310-constraints-lt3 "pip install -r $D/req-pandas-310.txt -c $D/constraints-lt3.txt" $C ;;
six)
  C=check_six.py
  runcase s1-pip-kaggle 'pip install kaggle' $C
  runcase s2-uv-kaggle 'uv pip install kaggle' $C
  runcase s3-kaggle-dateutil300 'pip install kaggle "python-dateutil==3.0.0"' $C
  runcase f1-plus-six 'pip install kaggle six' $C
  runcase f2-dateutil-lt4 'pip install kaggle "python-dateutil<4"' $C
  runcase f3-upgrade-path-keeps-six "pip install kaggle 'python-dateutil<3' && echo '\$ $UPG' && $UPG" $C
  runcase f4-kaggle-git-main 'pip install "kaggle @ git+https://github.com/Kaggle/kaggle-cli.git"' $C ;;
esac
rm -f "$OUT/.chk"
cat "$RES" >> "$GITHUB_STEP_SUMMARY"
