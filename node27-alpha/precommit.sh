#!/usr/bin/env bash
# Usage: precommit.sh <nodeenv version> <language_version or ''>. System node is removed first by the workflow.
set -u
NV="$1"; LV="$2"
w="/tmp/pc-$NV-${LV:-default}"; rm -rf "$w"; mkdir -p "$w"; cd "$w"
python -m venv .venv; . .venv/bin/activate
pip install -q pre-commit==4.7.0 "nodeenv==$NV"
git init -q .; git config user.email r@example.com; git config user.name r
{
  echo 'repos:'
  echo '- repo: local'
  echo '  hooks:'
  echo '  - id: node-version'
  echo '    name: node-version'
  echo '    language: node'
  echo '    entry: node --version'
  echo '    pass_filenames: false'
  echo '    always_run: true'
  echo "    additional_dependencies: ['semver@7.8.6']"
  [ -n "$LV" ] && echo "    language_version: $LV"
} > .pre-commit-config.yaml
cat .pre-commit-config.yaml
echo "x" > a.txt; git add -A
echo "=== pre-commit $(pre-commit --version) nodeenv $(python -m nodeenv --version) system node: $(command -v node || echo none)"
echo '$ pre-commit run --all-files'
PRE_COMMIT_HOME="$w/cache" pre-commit run --all-files 2>&1 | tail -n 25
rc=${PIPESTATUS[0]}
[ -f "$w/cache/pre-commit.log" ] && grep -E "Error|invalid literal" "$w/cache/pre-commit.log" | head -5
echo "RESULT pre-commit nodeenv=$NV language_version=${LV:-unset} exit=$rc"
