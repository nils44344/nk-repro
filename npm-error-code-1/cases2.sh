#!/usr/bin/env bash
# Round 2: full output heads, npm run build lines, and npm 12 via `npm install-scripts approve`.
set +e
W="$PWD/c1work2"; rm -rf "$W"; mkdir -p "$W"
say(){ echo; echo "=================== $*"; }
run(){ echo "\$ $*"; "$@" > "$W/out.txt" 2>&1; local rc=$?; echo "(output: $(wc -l < "$W/out.txt") lines; first 12, then every 'npm error' line that is not 'gyp info')"; grep -v "^npm notice\|npm warn deprecated" "$W/out.txt" | head -n 12; echo "..."; grep -n "^npm error" "$W/out.txt" | grep -v "gyp info" | head -n 30; echo "exit=$rc"; }
NPMV=$(npm -v); MAJ=${NPMV%%.*}; echo "node $(node -v), npm $NPMV"
app(){ rm -rf "$W/$1"; mkdir -p "$W/$1"; cd "$W/$1"; echo '{"name":"app","version":"1.0.0","private":true}' > package.json; }
mkdir -p "$W/fail-dep"; cd "$W/fail-dep"
echo '{"name":"fail-dep","version":"1.0.0","scripts":{"postinstall":"node setup.js"}}' > package.json
echo 'console.log("fail-dep: downloading binary..."); console.error("fail-dep: FOO_TOKEN is not set, cannot download"); process.exit(1)' > setup.js
npm pack --silent > /dev/null
mkdir -p "$W/gyp-dep"; cd "$W/gyp-dep"
echo '{"name":"gyp-dep","version":"1.0.0","main":"index.js"}' > package.json
echo "{ 'targets': [ { 'target_name': 'addon', 'sources': [ 'addon.c' ] } ] }" > binding.gyp
printf '#include <node_api.h>\nint broken( {\n' > addon.c; echo 'module.exports = 1' > index.js
npm pack --silent > /dev/null

say "B: npm run build, build script throws (all npm lines)"
app b; node -e "const j=require('./package.json');j.scripts={build:'node build.js'};require('fs').writeFileSync('package.json',JSON.stringify(j,null,2))"
echo 'throw new Error("Cannot find module ./config.json from build.js")' > build.js
npm run build > out.txt 2>&1; echo "exit=$?"; grep -n "^npm\|^>" out.txt; echo "lines: $(wc -l < out.txt)"
say "B2: same, npm run build --loglevel=error"; npm run build --loglevel=error > out.txt 2>&1; echo "exit=$?"; grep -n "^npm" out.txt

for D in fail-dep gyp-dep; do
  say "$D: npm install"
  app "app-$D"; run npm install "$W/$D/$D-1.0.0.tgz"
  if [ "$MAJ" -ge 12 ]; then
    say "$D: npm 12, npm install-scripts approve $D, then npm rebuild $D"
    run npm install-scripts approve "$D"; node -p "JSON.stringify(require('./package.json').allowScripts)"; run npm rebuild "$D"
    say "$D: npm 12, approved, fresh npm install"; rm -rf node_modules package-lock.json; run npm install
  fi
done
