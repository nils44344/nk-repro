#!/usr/bin/env bash
# usage: probe.sh <eslint-version>
set -u
V="$1"
base="$RUNNER_TEMP/esl-$V"; rm -rf "$base"; mkdir -p "$base"; cd "$base"
echo '{"name":"p","private":true}' > package.json
npm i "eslint@$V" --no-audit --no-fund --loglevel=error >/dev/null 2>&1 || { echo "RESULT $V install-failed"; exit 0; }
echo "eslint installed: $(node -p "require('eslint/package.json').version")"
ES="node node_modules/eslint/bin/eslint.js"

mk() { # dir, withmeta(0/1), version-string
  mkdir -p "$1/src"; cd "$1"
  echo "const a = 1;" > src/app.js
  printf 'module.exports = { meta: {}, create(ctx) { return {}; } };\n' > my-rule.js
  if [ "$2" = "1" ]; then
    printf "const myRule = require('./my-rule.js');\nmodule.exports = [{ plugins: { local: { meta: { name: 'local', version: '%s' }, rules: { check: myRule } } }, rules: { 'local/check': 'error' } }];\n" "$3" > eslint.config.js
  else
    printf "const myRule = require('./my-rule.js');\nmodule.exports = [{ plugins: { local: { rules: { check: myRule } } }, rules: { 'local/check': 'error' } }];\n" > eslint.config.js
  fi
}
edit_rule() { printf "module.exports = { meta: {}, create(ctx) { return { Identifier(node) { ctx.report({ node, message: 'banned' }); } }; } };\n" > my-rule.js; }
ex() { "$@" >/dev/null 2>&1; echo $?; }

for strat in metadata content; do
  # case A: no plugin meta, edit rule
  d="$base/A-$strat"; mk "$d" 0 ""; cd "$d"; ln -s "$base/node_modules" node_modules 2>/dev/null || cp -r "$base/node_modules" node_modules
  w=$(ex $ES --cache --cache-strategy $strat src); sleep 1.3; edit_rule
  c=$(ex $ES --cache --cache-strategy $strat src); n=$(ex $ES src)
  echo "RESULT $V | A no-meta edit-rule | strategy=$strat | warm=$w cached-after-edit=$c clean-run=$n"
  # case A2: same, then delete the cache file
  rm -f .eslintcache; r=$(ex $ES --cache --cache-strategy $strat src)
  echo "RESULT $V | A2 after deleting .eslintcache | strategy=$strat | cached=$r"
  # case B: meta present, version bumped with the edit
  d="$base/B-$strat"; mk "$d" 1 "1.0.0"; cd "$d"; ln -s "$base/node_modules" node_modules 2>/dev/null || cp -r "$base/node_modules" node_modules
  w=$(ex $ES --cache --cache-strategy $strat src); sleep 1.3; edit_rule
  sed -i "s/version: '1.0.0'/version: '1.0.1'/" eslint.config.js
  c=$(ex $ES --cache --cache-strategy $strat src)
  echo "RESULT $V | B meta, version bumped with the edit | strategy=$strat | warm=$w cached-after-edit=$c"
  # case C: meta present, rule edited, version NOT bumped
  d="$base/C-$strat"; mk "$d" 1 "1.0.0"; cd "$d"; ln -s "$base/node_modules" node_modules 2>/dev/null || cp -r "$base/node_modules" node_modules
  w=$(ex $ES --cache --cache-strategy $strat src); sleep 1.3; edit_rule
  c=$(ex $ES --cache --cache-strategy $strat src)
  echo "RESULT $V | C meta present, version NOT bumped | strategy=$strat | warm=$w cached-after-edit=$c"
done
echo "RESULT $V done"
