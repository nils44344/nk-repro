#!/usr/bin/env bash
# Usage: nodeenv.sh <nodeenv version>. Runs nodeenv with several --node values; records exit codes.
set -u
NV="$1"
python -m venv "/tmp/ne-$NV"; . "/tmp/ne-$NV/bin/activate"
pip install -q "nodeenv==$NV"
echo "=== python $(python -V 2>&1) nodeenv $(nodeenv --version)"
for spec in DEFAULT latest lts 26.13.1; do
  dir="/tmp/env-$NV-$spec"; rm -rf "$dir"
  if [ "$spec" = DEFAULT ]; then cmd=(nodeenv --prebuilt "$dir"); else cmd=(nodeenv --prebuilt --node="$spec" "$dir"); fi
  echo "\$ ${cmd[*]}"
  "${cmd[@]}" 2>&1 | tail -n 25
  rc=${PIPESTATUS[0]}
  ver=$([ -x "$dir/bin/node" ] && "$dir/bin/node" -v || echo none)
  echo "RESULT nodeenv=$NV node=$spec exit=$rc installed=$ver"
done
