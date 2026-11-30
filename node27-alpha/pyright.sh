#!/usr/bin/env bash
# Usage: pyright.sh <nodeenv version> <PYRIGHT_PYTHON_NODE_VERSION or ''> [extra]
set -u
NV="$1"; PV="$2"; EXTRA="${3:-}"
d="/tmp/pr-$NV-${PV:-none}-${EXTRA:-plain}"; python -m venv "$d"; . "$d/bin/activate"
pip install -q "pyright${EXTRA:+[$EXTRA]}==1.1.414" "nodeenv==$NV"
export PYRIGHT_PYTHON_GLOBAL_NODE=0 PYRIGHT_PYTHON_ENV_DIR="$d/nodeenv"
[ -n "$PV" ] && export PYRIGHT_PYTHON_NODE_VERSION="$PV"
echo "=== pyright 1.1.414 extra=${EXTRA:-none} nodeenv $(python -m nodeenv --version) PYRIGHT_PYTHON_GLOBAL_NODE=0 PYRIGHT_PYTHON_NODE_VERSION=${PV:-unset}"
echo '$ pyright --version'
pyright --version 2>&1 | tail -n 80
rc=${PIPESTATUS[0]}
echo "RESULT pyright nodeenv=$NV PYRIGHT_PYTHON_NODE_VERSION=${PV:-unset} extra=${EXTRA:-none} exit=$rc"
